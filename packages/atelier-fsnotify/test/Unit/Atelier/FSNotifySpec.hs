-- | Checks that "Atelier.FSNotify" behaves like "System.FSNotify".
--
-- Each scenario is run against both libraries on identical, separate
-- directories and the (kind, relative path, is-directory) triples of the
-- observed events are compared.
module Unit.Atelier.FSNotifySpec (test_FSNotify) where

import Control.Concurrent (threadDelay)
import Control.Exception (bracket)
import Data.IORef (atomicModifyIORef', newIORef, readIORef, writeIORef)
import Data.Time (UTCTime, getCurrentTime)
import Data.Unique (hashUnique, newUnique)
import Effectful (runEff)
import System.Directory
    ( createDirectory
    , createDirectoryIfMissing
    , getTemporaryDirectory
    , removeDirectoryRecursive
    , removeFile
    )
import System.FilePath (makeRelative, (</>))
import System.IO (appendFile, writeFile)
import System.Timeout (timeout)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))

import Atelier.FileSystem.Path qualified as Path
import Control.Concurrent qualified as Concurrent
import Data.Set qualified as Set
import System.FSNotify qualified as FSNotify

import Atelier.FSNotify qualified as Atelier
import Atelier.FSNotify.Event qualified as Event


-- | Comparable summary of an event.
data Summary = Summary String FilePath Bool
    deriving stock (Eq, Ord, Show)


summarise :: FilePath -> FSNotify.Event -> Summary
summarise root ev =
    Summary
        (kind ev)
        (makeRelative root (FSNotify.eventPath ev))
        (FSNotify.eventIsDirectory ev == FSNotify.IsDirectory)
  where
    kind = \case
        FSNotify.Added {} -> "Added"
        FSNotify.Modified {} -> "Modified"
        FSNotify.ModifiedAttributes {} -> "ModifiedAttributes"
        FSNotify.Removed {} -> "Removed"
        FSNotify.WatchedDirectoryRemoved {} -> "WatchedDirectoryRemoved"
        FSNotify.CloseWrite {} -> "CloseWrite"
        FSNotify.Unknown {} -> "Unknown"


withTempDir :: (FilePath -> IO a) -> IO a
withTempDir act = do
    tmp <- getTemporaryDirectory
    bracket
        ( do
            n <- newUnique
            let dir = tmp </> ("atelier-fsnotify-test-" <> show (hashUnique n))
            createDirectoryIfMissing True dir
            pure dir
        )
        removeDirectoryRecursive
        act


-- | Time to let the OS deliver events.
settle :: IO ()
settle = threadDelay 20_000


abs' :: FilePath -> Path.Absolute
abs' = either (error . show) id . Path.fromFilePath


drain :: (Ord b) => Concurrent.Chan a -> (a -> b) -> IO (Set b)
drain chan f = go Set.empty
  where
    go acc = do
        r <- timeout 100_000 $ Concurrent.readChan chan
        case r of
            Nothing -> pure acc
            Just e -> go (Set.insert (f e) acc)


-- | Watch the same directory with both libraries at the same time, perform
-- the action once, and return what each library saw (upstream, atelier).
--
-- Watching simultaneously means both see exactly the same filesystem
-- activity, so timing and cleanup noise affects both equally.
observeBoth :: Bool -> Bool -> FilePath -> IO () -> IO (Set Summary, Set Summary)
observeBoth recursive useChan dir act = do
    upRef <- newIORef Set.empty
    atRef <- newIORef Set.empty
    startRef <- newIORef =<< getCurrentTime
    upChan <- Concurrent.newChan
    atChan <- Concurrent.newChan
    let insert ref s = atomicModifyIORef' ref \es -> (Set.insert s es, ())
    bracket FSNotify.startManager FSNotify.stopManager \um -> do
        runEff $ Atelier.run $ Atelier.withManager \am -> do
            stopUp <-
                liftIO
                    $ if useChan
                        then
                            (if recursive then FSNotify.watchTreeChan else FSNotify.watchDirChan)
                                um
                                dir
                                (const True)
                                upChan
                        else
                            (if recursive then FSNotify.watchTree else FSNotify.watchDir)
                                um
                                dir
                                (const True)
                                (insert upRef . stamped dir)
            stopAt <-
                if useChan
                    then
                        (if recursive then Atelier.watchTreeChan else Atelier.watchDirChan)
                            am
                            (abs' dir)
                            (const True)
                            atChan
                    else
                        if recursive
                            then
                                Atelier.watchTree
                                    am
                                    (abs' dir)
                                    (const True)
                                    (liftIO . insert atRef . stamped dir . Event.toFSNotifyEvent)
                            else
                                Atelier.watchDir
                                    am
                                    (abs' dir)
                                    (const True)
                                    (liftIO . insert atRef . stamped dir . Event.toFSNotifyEvent)
            liftIO $ settle >> (getCurrentTime >>= writeIORef startRef) >> act >> settle
            liftIO stopUp
            stopAt
    start <- readIORef startRef
    (up, at) <-
        if useChan
            then (,) <$> drain upChan (stamped dir) <*> drain atChan (stamped dir . Event.toFSNotifyEvent)
            else (,) <$> readIORef upRef <*> readIORef atRef
    -- Drop events from before the action (setup, watch registration): how a
    -- recursive watcher reports pre-existing directories is racy.
    let since = Set.map snd . Set.filter ((>= start) . fst)
    pure (since up, since at)


scenario :: String -> Bool -> (FilePath -> IO ()) -> (FilePath -> IO ()) -> TestTree
scenario name recursive setup act =
    testGroup
        name
        [ vs "callback" False
        , vs "channel" True
        ]
  where
    vs label useChan = testCase label do
        (expected, actual) <- withTempDir \d -> do
            setup d
            observeBoth recursive useChan d (act d)
        assertBool "upstream saw at least one event" $ not $ null expected
        actual @?= expected


test_FSNotify :: TestTree
test_FSNotify =
    testGroup
        "Atelier.FSNotify matches System.FSNotify"
        [ scenario
            "watchDir: create file"
            False
            (const pass)
            \d -> writeFile (d </> "a.txt") "x"
        , scenario
            "watchDir: modify file"
            False
            (\d -> writeFile (d </> "a.txt") "x")
            \d ->
                appendFile (d </> "a.txt") "y"
        , scenario
            "watchDir: remove file"
            False
            (\d -> writeFile (d </> "a.txt") "x")
            \d -> removeFile (d </> "a.txt")
        , scenario
            "watchDir: create directory"
            False
            (const pass)
            \d -> createDirectory (d </> "sub")
        , scenario
            "watchDir: many events (all delivered)"
            False
            (const pass)
            \d ->
                traverse_ (\(i :: Int) -> writeFile (d </> ("f" <> show i)) "x") [1 .. 5]
        , scenario
            "watchTree: file in new subdirectory"
            True
            (\d -> createDirectory (d </> "sub"))
            \d ->
                writeFile (d </> "sub" </> "a.txt") "x"
        , scenario
            "watchTree: remove nested file"
            True
            (\d -> createDirectory (d </> "sub") >> writeFile (d </> "sub" </> "a.txt") "x")
            \d -> removeFile (d </> "sub" </> "a.txt")
        , testCase "predicate filters events" do
            got <- withTempDir \d -> do
                ref <- newIORef Set.empty
                runEff $ Atelier.run $ Atelier.withManager \m -> do
                    let pr e = Event.eventPath e == abs' (d </> "wanted")
                        record e = liftIO $ atomicModifyIORef' ref \es ->
                            ( Set.insert (summarise d $ Event.toFSNotifyEvent e) es
                            , ()
                            )
                    _ <- Atelier.watchDir m (abs' d) pr record
                    liftIO
                        $ settle
                            *> writeFile (d </> "ignored") "x"
                            *> writeFile (d </> "wanted") "x"
                            *> settle
                readIORef ref
            assertBool "saw events for the wanted file" $ not $ null got
            assertBool
                ("only wanted events, got " <> show got)
                (all (\(Summary _ p _) -> p == "wanted") got)
        , testCase "stopListening stops delivery (watchDir)" do
            n <- withTempDir \d -> do
                ref <- newIORef (0 :: Int)
                runEff $ Atelier.run $ Atelier.withManager \m -> do
                    stop <- Atelier.watchDir m (abs' d) (const True) \_ -> liftIO $ atomicModifyIORef' ref \x -> (x + 1, ())
                    liftIO settle
                    stop
                    liftIO $ writeFile (d </> "late") "x" >> settle
                readIORef ref
            n @?= 0
        ]


stamped :: FilePath -> FSNotify.Event -> (UTCTime, Summary)
stamped root ev = (FSNotify.eventTime ev, summarise root ev)

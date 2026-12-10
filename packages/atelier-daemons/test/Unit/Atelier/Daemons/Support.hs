-- | Helpers shared by the daemon specs.
module Unit.Atelier.Daemons.Support
    ( abs'
    , holding
    , pidFile
    , withTempDir
    )
where

import Control.Exception (bracket)
import Data.Unique (hashUnique, newUnique)
import System.Directory
    ( createDirectoryIfMissing
    , getTemporaryDirectory
    , removeDirectoryRecursive
    )
import System.FilePath ((</>))
import System.IO (hClose, openFile)

import Atelier.FileSystem.Path qualified as Path

import Atelier.Daemons.PidFile (PidFile (..))


-- | Run the action with a fresh temporary directory, removed afterwards.
withTempDir :: (FilePath -> IO a) -> IO a
withTempDir act = do
    tmp <- getTemporaryDirectory
    bracket
        ( do
            n <- newUnique
            let dir = tmp </> ("atelier-daemons-test-" <> show (hashUnique n))
            createDirectoryIfMissing True dir
            pure dir
        )
        removeDirectoryRecursive
        act


abs' :: FilePath -> Path.Absolute
abs' = either (error . show) id . Path.fromFilePath


pidFile :: FilePath -> PidFile
pidFile dir = PidFile $ abs' $ dir </> "pid"


-- | Create the pid file and keep it open for writing while the action runs.
holding :: FilePath -> (() -> IO a) -> IO a
holding dir act =
    bracket (openFile (dir </> "pid") WriteMode) hClose \_ -> act ()

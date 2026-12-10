-- | Tests for "Atelier.Daemons.PidFile".
module Unit.Atelier.Daemons.PidFileSpec (test_PidFile) where

import Effectful (IOE, runEff)
import Effectful.Concurrent (Concurrent, runConcurrent)
import Effectful.FileSystem (FileSystem, runFileSystem)
import System.FilePath ((</>))
import System.IO (writeFile)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))

import Atelier.Daemons.PidFile (isLocked, waitUntilUnlocked)
import Unit.Atelier.Daemons.Support (holding, pidFile, withTempDir)


test_PidFile :: TestTree
test_PidFile =
    testGroup
        "Atelier.Daemons.PidFile"
        [ testGroup
            "isLocked"
            [ testCase "is False when the file does not exist" do
                withTempDir \dir -> do
                    locked <- runFs $ isLocked $ pidFile dir
                    locked @?= False
            , testCase "is False when the file exists but nobody holds it" do
                withTempDir \dir -> do
                    writeFile (dir </> "pid") "1"
                    locked <- runFs $ isLocked $ pidFile dir
                    locked @?= False
            , testCase "is True while the file is held open for writing" do
                withTempDir \dir -> do
                    holding dir \_ -> do
                        locked <- runFs $ isLocked $ pidFile dir
                        locked @?= True
            ]
        , testGroup
            "waitUntilUnlocked"
            [ testCase "returns True immediately when unlocked" do
                withTempDir \dir -> do
                    writeFile (dir </> "pid") "1"
                    ok <- runFsC $ waitUntilUnlocked 1_000 $ pidFile dir
                    ok @?= True
            , testCase "returns False when the lock outlasts the timeout" do
                withTempDir \dir -> do
                    holding dir \_ -> do
                        ok <- runFsC $ waitUntilUnlocked 1_000 $ pidFile dir
                        ok @?= False
            ]
        ]


runFs :: Eff '[FileSystem, IOE] a -> IO a
runFs = runEff . runFileSystem


runFsC :: Eff '[Concurrent, FileSystem, IOE] a -> IO a
runFsC = runEff . runFileSystem . runConcurrent

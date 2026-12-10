-- | Tests for "Atelier.Daemons".
module Unit.Atelier.DaemonsSpec (test_Daemons) where

import Control.Concurrent (threadDelay)
import Control.Exception (bracket)
import Effectful (runEff)
import System.Directory (findExecutable)
import System.FilePath ((</>))
import System.IO (writeFile)
import System.Timeout (timeout)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, assertFailure, testCase, (@?=))

import Data.List qualified as List
import System.Process qualified as Process

import Atelier.Daemons (forceKillAndWait, isRunning)
import Unit.Atelier.Daemons.Support (abs', holding, pidFile, withTempDir)

import Atelier.Daemons qualified as Daemons


test_Daemons :: TestTree
test_Daemons =
    testGroup
        "Atelier.Daemons"
        [ testGroup
            "isRunning"
            [ testCase "is False for a missing pid file" do
                withTempDir \dir -> do
                    running <- runDaemons $ isRunning $ pidFile dir
                    running @?= False
            , testCase "is True while the pid file is held" do
                withTempDir \dir -> do
                    holding dir \_ -> do
                        running <- runDaemons $ isRunning $ pidFile dir
                        running @?= True
            ]
        , testGroup
            "forceKillAndWait"
            [ testCase "fails when the pid file is missing" do
                withTempDir \dir -> do
                    r <- runDaemons $ forceKillAndWait $ pidFile dir
                    assertBool "expected Left" $ isLeft r
            , testCase "fails when the pid file does not contain a pid" do
                withTempDir \dir -> do
                    writeFile (dir </> "pid") "not-a-pid"
                    r <- runDaemons $ forceKillAndWait $ pidFile dir
                    assertBool "expected Left" $ isLeft r
            , testCase "kills the process named in the pid file" do
                withTempDir \dir -> do
                    bracket (Process.spawnProcess "sleep" ["60"]) Process.terminateProcess \ph -> do
                        mPid <- Process.getPid ph
                        pid <- maybe (assertFailure "process already exited") pure mPid
                        writeFile (dir </> "pid") $ show pid
                        r <- runDaemons $ forceKillAndWait $ pidFile dir
                        assertBool "expected Right" $ isRight r
                        exited <- timeout 5_000_000 $ Process.waitForProcess ph
                        assertBool "process should have exited" $ isJust exited
            ]
        , testGroup
            "daemonizeProgramTo"
            [ testCase "runs the program and writes its output to the log file" do
                withTempDir \dir -> do
                    sh <- findExecutable "sh" >>= maybe (assertFailure "no sh on PATH") pure
                    let logFile = dir </> "log"
                    writeFile logFile ""
                    runDaemons
                        $ Daemons.daemonizeProgramTo (abs' sh) (Just $ abs' logFile) ["-c", "echo hello"]
                    out <- waitForContents logFile
                    out @?= "hello\n"
            ]
        ]
  where
    runDaemons = runEff . Daemons.run


-- | Poll until the file is non-empty, failing after a few seconds.
--
-- Reads via @cat@: the daemon's log handle is still open in this process, so
-- GHC's own file locking would reject a Haskell-side read.
waitForContents :: FilePath -> IO String
waitForContents path = go (100 :: Int)
  where
    go 0 = assertFailure "timed out waiting for output"
    go n = do
        s <- Process.readProcess "cat" [path] ""
        if List.null s && n > 0
            then threadDelay 50_000 *> go (n - 1)
            else pure s

module Unit.Tricorder.Daemon.Ghci.ProcessSpec (test_Process) where

import Atelier.Effects.Log (Message (..))
import Atelier.Time (Millisecond)
import Control.Concurrent (threadDelay)
import Control.Concurrent.STM (newTVarIO)
import Control.Exception (IOException, catch)
import Data.Char (isDigit)
import Data.IORef (modifyIORef', newIORef, readIORef, writeIORef)
import Data.Time.Units (Second)
import Effectful (runEff)
import Effectful.Concurrent (runConcurrent)
import Effectful.Exception (trySync)
import Effectful.Writer.Static.Shared (runWriter)
import System.IO (hGetLine)
import System.Posix.Signals (nullSignal, sigKILL, signalProcess)
import System.Process.Typed
    ( createPipe
    , getStderr
    , getStdin
    , getStdout
    , setCreateGroup
    , setStderr
    , setStdin
    , setStdout
    , shell
    , startProcess
    , stopProcess
    , waitExitCode
    )
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertFailure, testCase, (@?), (@?=))

import Atelier.Effects.Conc qualified as Conc
import Atelier.Effects.Delay qualified as Delay
import Atelier.Effects.Handles qualified as Handles
import Atelier.Effects.Log qualified as Log
import Atelier.Effects.Log.Severity qualified as Severity
import Atelier.Effects.Process.Group qualified as Process.Group
import Atelier.Effects.Timeout qualified as Timeout
import Atelier.Process.Typed qualified as Process.Typed
import Atelier.Types.Semaphore qualified as Sem
import Data.Text qualified as T
import Effectful.Process qualified as Eff.Process
import System.Process qualified
import System.Timeout qualified

import Tricorder.Daemon.Ghci.InterruptDecision (InterruptDecision (..))
import Tricorder.Daemon.Ghci.Process (Error (..), Process (..), UnexpectedExit (..))
import Tricorder.Daemon.Ghci.Session.State (State (..))

import Tricorder.Daemon.Ghci.InterruptDecision qualified as InterruptDecision
import Tricorder.Daemon.Ghci.Process qualified as Process


test_Process :: TestTree
test_Process =
    testGroup
        "Process"
        [ testGroup "decideInterrupt" testDecideInterrupt
        , testGroup "drainUntil" testDrainUntil
        , testGroup "execGhci" testExecGhciScope
        , testGroup "execGhci (stale marker desync)" testExecGhciStaleMarker
        , testGroup "execGhci (sync marker scope independence)" testSyncMarkerScopeIndependent
        , testGroup "waitForBannerOrFail" testWaitForBannerOrFail
        , testGroup "withProcessGroup (process group)" testWithProcessGroupCleanup
        , testGroup "terminateProcessGroup (process group)" testTerminateProcessGroup
        ]


-- | Mirrors the private 'markerFor' helper (not exported), using the same
-- reconstruction as 'testExecGhciStaleMarker' below.
finishMarker :: Int -> Text
finishMarker n = "#~TRI-FINISH-" <> show n <> "~#"


testDrainUntil :: [TestTree]
testDrainUntil =
    [ testCase "returns accumulated non-marker lines in order and stops at the marker" do
        (r, w) <- System.Process.createPipe
        (result, _msgs) <-
            runEff
                . runWriter @[Message]
                . Log.runWriter
                . Handles.run
                $ do
                    for_ ["line1", "line2", finishMarker 1, "line3"] (Handles.hPutTextLn w)
                    Handles.hClose w
                    Process.drainUntil r (finishMarker 1) (\_ -> pure ())
        result @?= ["line1", "line2"]
    , testCase "streams each non-marker line to onLine, in order, before returning" do
        (r, w) <- System.Process.createPipe
        seenRef <- newIORef []
        (result, _msgs) <-
            runEff
                . runWriter @[Message]
                . Log.runWriter
                . Handles.run
                $ do
                    for_ ["a", "b", "c", finishMarker 2] (Handles.hPutTextLn w)
                    Handles.hClose w
                    Process.drainUntil r (finishMarker 2) (\l -> liftIO $ modifyIORef' seenRef (l :))
        seen <- reverse <$> readIORef seenRef
        seen @?= ["a", "b", "c"]
        result @?= seen
    , testCase "skips a stale marker with a different suffix and keeps draining" do
        (r, w) <- System.Process.createPipe
        (result, _msgs) <-
            runEff
                . runWriter @[Message]
                . Log.runWriter
                . Handles.run
                $ do
                    -- 'finishMarker 5' is a leftover from a prior, interrupted
                    -- command; the drain waiting for 'finishMarker 9' must
                    -- skip it rather than stopping.
                    for_ ["before", finishMarker 5, "after", finishMarker 9] (Handles.hPutTextLn w)
                    Handles.hClose w
                    Process.drainUntil r (finishMarker 9) (\_ -> pure ())
        result @?= ["before", "after"]
    , testCase
        "throws UnexpectedExit with ALL accumulated lines (in order) on EOF, not just the last one"
        do
            (r, w) <- System.Process.createPipe
            (outcome, _msgs) <-
                runEff
                    . runWriter @[Message]
                    . Log.runWriter
                    . Handles.run
                    $ do
                        for_ ["first", "second", "third"] (Handles.hPutTextLn w)
                        Handles.hClose w -- EOF before the marker ever arrives
                        trySync (Process.drainUntil r (finishMarker 1) (\_ -> pure ()))
            case outcome of
                Right ls -> assertFailure ("expected UnexpectedExit, got: " <> show ls)
                Left ex -> case fromException ex of
                    Just (UnexpectedExit (MkUnexpectedExit m ls)) -> do
                        m @?= finishMarker 1
                        ls
                            @?= "Reached EOF before reading marker from GHCi.\nWas looking for marker '#~TRI-FINISH-1~#', but no such marker was found.\nAccumulated output from GHCi so far:\nfirst\nsecond\nthird"
                    other -> assertFailure ("expected UnexpectedExit, got: " <> show other)
    , testCase "throws UnexpectedExit with no lines when EOF is reached immediately" do
        (r, w) <- System.Process.createPipe
        (outcome, _msgs) <-
            runEff
                . runWriter @[Message]
                . Log.runWriter
                . Handles.run
                $ do
                    Handles.hClose w
                    trySync (Process.drainUntil r (finishMarker 1) (\_ -> pure ()))
        case outcome of
            Right ls -> assertFailure ("expected UnexpectedExit, got: " <> show ls)
            Left ex -> case fromException ex of
                Just (UnexpectedExit (MkUnexpectedExit m ls)) -> do
                    m @?= finishMarker 1
                    let expected =
                            "Reached EOF before reading marker from GHCi.\nWas looking for marker '#~TRI-FINISH-1~#', but no such marker was found.\nGHCi returned no output before we reached what we believe is EOF.\nGot the following exception when attempting to read from GHCi:\n<file descriptor:"
                    (expected `T.isPrefixOf` ls)
                        @? ( "error message does not start with expected prefix\nExpected:\n"
                                <> show expected
                                <> "\nActual:\n"
                                <> show ls
                           )
                other -> assertFailure ("expected UnexpectedExit, got: " <> show other)
    , testCase
        "logs an ERROR mentioning the missing marker and the exception when EOF is reached with no output"
        do
            (r, w) <- System.Process.createPipe
            (_outcome, msgs) <-
                runEff
                    . runWriter @[Message]
                    . Log.runWriter
                    . Handles.run
                    $ do
                        Handles.hClose w
                        trySync (Process.drainUntil r (finishMarker 3) (\_ -> pure ()))
            case filter (\m -> m.severity == Severity.ERROR) msgs of
                [] -> assertFailure "expected an ERROR log message"
                (logMsg : _) -> do
                    (finishMarker 3 `T.isInfixOf` logMsg.text) @?= True
                    ("GHCi returned no output" `T.isInfixOf` logMsg.text) @?= True
    , testCase "logs an ERROR including the accumulated output when EOF is reached mid-output" do
        (r, w) <- System.Process.createPipe
        (_outcome, msgs) <-
            runEff
                . runWriter @[Message]
                . Log.runWriter
                . Handles.run
                $ do
                    for_ ["oops-line-1", "oops-line-2"] (Handles.hPutTextLn w)
                    Handles.hClose w
                    trySync (Process.drainUntil r (finishMarker 4) (\_ -> pure ()))
        case filter (\m -> m.severity == Severity.ERROR) msgs of
            [] -> assertFailure "expected an ERROR log message"
            (logMsg : _) -> do
                (finishMarker 4 `T.isInfixOf` logMsg.text) @?= True
                ("oops-line-1" `T.isInfixOf` logMsg.text) @?= True
                ("oops-line-2" `T.isInfixOf` logMsg.text) @?= True
    ]


-- | Regression for the touch-during-reload desync. Interrupting a *Busy* GHCi
-- (a reload in flight) leaves a stale sync marker in the stdout/stderr buffers
-- ahead of the next command's real output. Because 'drainUntil' used to stop on
-- ANY marker-prefix line, the next 'execGhci' matched that stale marker and
-- returned *before its command ran* — surfacing as @All good. (0 modules)@ (or,
-- on the other timing, a hang). 'execGhci' must skip markers that aren't its
-- own and stop only on the marker it is waiting for.
testExecGhciStaleMarker :: [TestTree]
testExecGhciStaleMarker =
    [ testCase "skips a stale leftover marker and returns the command's real output" do
        (stdinR, stdinW) <- System.Process.createPipe
        (stdoutR, stdoutW) <- System.Process.createPipe
        (stderrR, stderrW) <- System.Process.createPipe
        -- A dummy process handle to fill the record; 'execGhci' never uses it.
        p <-
            startProcess
                $ setStdin createPipe
                $ setStdout createPipe
                $ setStderr createPipe
                $ shell "true"
        _ <- waitExitCode p
        stateVar <- newTVarIO (Idle 9)
        let gp =
                Process
                    { stdin = stdinW
                    , stdout = stdoutR
                    , stderr = stderrR
                    , handle = p
                    , stateVar
                    }
            -- Mirrors 'markerFor': "#~TRI-FINISH-<n>~#".
            marker n = "#~TRI-FINISH-" <> show (n :: Int) <> "~#" :: Text
        result <-
            runEff
                . runConcurrent
                . Timeout.run
                . Delay.runIO
                . Handles.run
                . Log.runNoOp
                . Conc.runIO
                $ do
                    -- A stale 'marker 5' (left by a prior interrupted reload)
                    -- precedes the fresh command's real output + its 'marker 9'
                    -- (state is 'Idle 9', so 'execGhci' waits for marker 9).
                    for_ [marker 5, "out-line", marker 9] (Handles.hPutTextLn stdoutW)
                    for_ [marker 5, "err-line", marker 9] (Handles.hPutTextLn stderrW)
                    Handles.hClose stdoutW
                    Handles.hClose stderrW
                    -- Keep the stdin read-end alive across the write inside
                    -- 'execGhci' (otherwise it is GC-finalised → broken pipe).
                    r <- Process.exec gp "reload" (\_ -> pure ())
                    Handles.hClose stdinR
                    pure r
        _ <- (Right <$> stopProcess p) `catch` \(_ :: SomeException) -> pure (Left ())
        result @?= ["out-line", "err-line"]
    ]


-- | Root-cause regression for the "stuck Building…" stall. A SIGINT-interrupted
-- ':reload' empties GHCi's interactive scope — it drops the implicit
-- @import Prelude@ (verified against ghci 9.10). A sync marker built from bare
-- Prelude names then fails to run instead of printing: @putStrLn@ is no longer
-- in scope, and neither is the @>>@ operator. The marker never appears, so
-- 'drainUntil' blocks until the watchdog fires. The marker must therefore use
-- only fully-qualified 'System.IO.hPutStrLn' statements (which survive the
-- emptied scope), one per stream, with no bare names or operators.
--
-- We assert on exactly what 'execGhci' writes to GHCi's stdin.
testSyncMarkerScopeIndependent :: [TestTree]
testSyncMarkerScopeIndependent =
    [ testCase "writes the finish marker using only fully-qualified names (no bare putStrLn / >>)" do
        (stdinR, stdinW) <- System.Process.createPipe
        (stdoutR, stdoutW) <- System.Process.createPipe
        (stderrR, stderrW) <- System.Process.createPipe
        p <-
            startProcess
                $ setStdin createPipe
                $ setStdout createPipe
                $ setStderr createPipe
                $ shell "true"
        _ <- waitExitCode p
        stateVar <- newTVarIO (Idle 9)
        let gp =
                Process
                    { stdin = stdinW
                    , stdout = stdoutR
                    , stderr = stderrR
                    , handle = p
                    , stateVar
                    }
            marker = "#~TRI-FINISH-9~#" :: Text
        written <-
            runEff
                . runConcurrent
                . Timeout.run
                . Delay.runIO
                . Handles.run
                . Log.runNoOp
                . Conc.runIO
                $ do
                    -- Pre-seed the marker on both streams so the drain returns
                    -- immediately; we only care about what was written to stdin.
                    Handles.hPutTextLn stdoutW marker
                    Handles.hPutTextLn stderrW marker
                    Handles.hClose stdoutW
                    Handles.hClose stderrW
                    _ <- Process.exec gp ":reload" (\_ -> pure ())
                    Handles.hClose stdinW
                    let readAll acc =
                            trySync (Handles.hGetLine stdinR) >>= \case
                                Left (_ :: SomeException) -> pure (reverse acc)
                                Right l -> readAll (l : acc)
                    readAll []
        _ <- (Right <$> stopProcess p) `catch` \(_ :: SomeException) -> pure (Left ())
        let blob = T.intercalate "\n" written
        (" >> " `T.isInfixOf` blob) @?= False
        ("System.IO.hPutStrLn System.IO.stdout" `T.isInfixOf` blob) @?= True
        ("System.IO.hPutStrLn System.IO.stderr" `T.isInfixOf` blob) @?= True
    ]


-- | Regression: when the build command exits before printing a GHCi banner,
-- 'waitForBannerOrFail' must surface the *complete* stderr output in the
-- 'StartupFailed' error. The original implementation snapshotted the captured
-- lines as soon as the process exited (it waited on 'waitExitCode'), racing
-- the concurrent stderr drain — so a burst of error lines still buffered in
-- the pipe was truncated, and the real cabal/build failure was lost.
testWaitForBannerOrFail :: [TestTree]
testWaitForBannerOrFail =
    [ testCase "captures the full stderr output when the command exits before the banner" do
        let lineCount = 200 :: Int
            lastLine = "err line " <> show lineCount
        -- The banner and error streams are pipes we drive ourselves, so the
        -- timing is deterministic rather than a race against the OS pipe buffer.
        (bannerOut, bannerOutW) <- System.Process.createPipe
        (errR, errW) <- System.Process.createPipe
        result <-
            runEff
                . runConcurrent
                . Timeout.run
                . Delay.runIO
                . Handles.run
                . Conc.runIO
                $ do
                    -- No banner will ever arrive: close the write end so the
                    -- wait sees EOF at once and takes the "command exited"
                    -- failure branch.
                    Handles.hClose bannerOutW
                    -- Producer: pause long enough that a snapshot-at-exit reads
                    -- an empty buffer, THEN stream the whole error log and
                    -- close so the drain sees EOF. A correct implementation
                    -- awaits that drain before reading the captured lines.
                    _ <- Conc.fork do
                        Delay.wait (30 :: Millisecond)
                        for_ [1 .. lineCount] \i ->
                            Handles.hPutTextLn errW ("err line " <> show i :: Text)
                        Handles.hClose errW
                    trySync (Process.waitForBannerOrFail (5 :: Second) bannerOut errR)
        case result of
            Right () -> assertFailure "expected waitForBannerOrFail to throw a startup error"
            Left ex -> case fromException ex of
                Just (StartupFailed msg) ->
                    (lastLine `T.isInfixOf` msg) @?= True
                other ->
                    assertFailure ("expected StartupFailed, got: " <> show other)
    ]


-- | Regression for orphaned/zombie build subprocesses on restart and shutdown.
--
-- The original leak was on the /graceful/ path: GHCi exits cleanly on @:quit@,
-- so its leader is reaped, yet the build subprocesses sharing its group linger.
-- 'withProcessGroup' must still sweep the whole group even after the leader has
-- gone. We simulate it with a leader that forks a long-lived child sharing its
-- group and exits on stdin input (mirroring @:quit@); after 'withProcessGroup'
-- returns, the child must be gone.
testWithProcessGroupCleanup :: [TestTree]
testWithProcessGroupCleanup =
    [ testCase "terminates the whole group on exit, even after the leader has exited" do
        childPidRef <- newIORef (Nothing :: Maybe Int)
        let scenario =
                runEff
                    . runConcurrent
                    . Timeout.run
                    . Delay.runIO
                    . Handles.run
                    . Conc.runIO
                    . Eff.Process.runProcess
                    $ Process.Group.withTerm procConfig \p -> do
                        -- First stdout line is the long-lived child's pid.
                        line <- Handles.hGetLine (Process.Typed.getStdout p)
                        liftIO $ writeIORef childPidRef (parsePid (T.unpack line))
                        -- Let the leader exit and reap it, so the cleanup runs
                        -- with the leader already gone — the path the bug needed.
                        Handles.hPutTextLn (Process.Typed.getStdin p) ""
                        Handles.hFlush (Process.Typed.getStdin p)
                        void $ Process.Typed.waitExitCode p
        -- Hard wall-clock bound: a regression must surface as a failed
        -- assertion, never as a hang that stalls the whole suite.
        outcome <- System.Timeout.timeout (8_000_000) scenario
        case outcome of
            Nothing -> assertFailure "test timed out (process did not settle)"
            Just () ->
                readIORef childPidRef >>= \case
                    Nothing -> assertFailure "could not capture the child pid"
                    Just childPid -> do
                        died <- waitForProcessDeath childPid
                        -- Never leak the child if the assertion fails.
                        ignoring (signalProcess sigKILL (fromIntegral childPid))
                        died @?= True
    ]
  where
    procConfig =
        setStdin createPipe
            $ setStdout createPipe
            $ setStderr createPipe
            $ shell "sleep 30 & echo \"$!\"; read _quit"


-- | 'terminateProcessGroup' must kill the whole group when called mid-flight
-- (the leader still alive) — the explicit early-termination path the test
-- runner uses to abort a one-shot @cabal repl test:…@ from another thread.
testTerminateProcessGroup :: [TestTree]
testTerminateProcessGroup =
    [ testCase "kills the whole group, not just the leader, mid-flight" do
        outcome <- System.Timeout.timeout (8_000_000) do
            p <-
                startProcess
                    $ setStdin createPipe
                    $ setStdout createPipe
                    $ setStderr createPipe
                    $ setCreateGroup True
                    $ shell "sleep 30 & echo \"$!\"; read _quit"
            childLine <- hGetLine (getStdout p)
            case parsePid childLine of
                Nothing -> do
                    ignoring (stopProcess p)
                    assertFailure ("could not parse child pid from: " <> show childLine)
                Just childPid -> do
                    runEff . Eff.Process.runProcess $ Process.Group.terminate p
                    died <- waitForProcessDeath childPid
                    -- Never leak the child if the assertion fails.
                    ignoring (signalProcess sigKILL (fromIntegral childPid))
                    pure died
        outcome @?= Just True
    ]


-- | Parse a pid printed on its own line (tolerating surrounding whitespace).
parsePid :: String -> Maybe Int
parsePid = readMaybe . takeWhile isDigit . dropWhile (not . isDigit)


-- | Swallow any exception from a best-effort cleanup action.
ignoring :: IO () -> IO ()
ignoring act = act `catch` \(_ :: SomeException) -> pure ()


-- | Poll for up to ~3s for the given pid to disappear from the process table.
-- @signalProcess nullSignal@ is a liveness probe: it throws once the process is
-- gone (and reaped by init after being orphaned).
waitForProcessDeath :: Int -> IO Bool
waitForProcessDeath pid = go (60 :: Int)
  where
    go 0 = not <$> alive
    go n = do
        a <- alive
        if not a then pure True else threadDelay 50_000 >> go (n - 1)
    alive =
        (signalProcess nullSignal (fromIntegral pid) >> pure True)
            `catch` \(_ :: IOException) -> pure False


testDecideInterrupt :: [TestTree]
testDecideInterrupt =
    -- Regression: an idle GHCi must not be SIGINT'd, since the matching
    -- sync-marker write would leave a stale marker line in stdout/stderr
    -- that the next 'execGhci' drain would match instead of the fresh one,
    -- desyncing the protocol and reporting "0 modules" or hanging.
    [ testCase "is a no-op when the session is Idle" do
        InterruptDecision.decide (Idle 7) @?= (Idle 7, NoOpIdle)
    , testCase "preserves the counter for any Idle state" do
        InterruptDecision.decide (Idle 0) @?= (Idle 0, NoOpIdle)
        InterruptDecision.decide (Idle 42) @?= (Idle 42, NoOpIdle)
    , testCase "advances to Idle (n+1) and emits SendInterruptFor n when Busy" do
        InterruptDecision.decide (Busy 7) @?= (Idle 8, SendInterruptFor 7)
    , testCase "advances correctly from Busy 0" do
        InterruptDecision.decide (Busy 0) @?= (Idle 1, SendInterruptFor 0)
    ]


-- | Pins down the 'Conc.scoped' fix in 'execGhci': when the drain forks
-- raise 'UnexpectedExit' (because the underlying process exited and EOF'd
-- the pipes), the exception must be CONTAINED inside 'execGhci' and
-- surfaced via the caller's 'trySync' — not propagated to the ambient
-- 'Conc.scoped' that called 'execGhci'.
--
-- Without the inner 'Conc.scoped' in 'execGhci', Ki propagates an
-- exception from a forked thread to its owning scope. If 'execGhci' forks
-- its drains directly into the ambient scope (the original bug), the
-- ambient scope is torn down — siblings die, the whole builder cycle
-- unwinds, and the daemon ends up in the "Restarting builder..." state
-- the user observed.
testExecGhciScope :: [TestTree]
testExecGhciScope =
    -- Spawn a real subprocess that exits immediately ('true'). Its
    -- stdout/stderr pipes EOF as soon as the child exits, which makes
    -- 'drainUntil' inside 'execGhci' throw 'UnexpectedExit' — exactly the
    -- mid-command termination path the fix exists to handle.
    [ testCase "contains drain exceptions inside its own scope so siblings survive" do
        p <-
            startProcess
                $ setStdin createPipe
                $ setStdout createPipe
                $ setStderr createPipe
                $ shell "true"
        -- Wait for the child to actually exit so the pipes are EOF before
        -- 'execGhci' starts draining (otherwise the drain blocks).
        _ <- waitExitCode p
        stateVar <- newTVarIO (Idle 0)
        let gp =
                Process
                    { stdin = getStdin p
                    , stdout = getStdout p
                    , stderr = getStderr p
                    , handle = p
                    , stateVar
                    }
        siblingDoneRef <- newIORef False
        result <-
            runEff
                . runConcurrent
                . Timeout.run
                . Delay.runIO
                . Handles.run
                . Log.runNoOp
                . Conc.runIO
                $ Conc.scoped do
                    -- A sibling fork in the SAME ambient scope. If the bug
                    -- regresses, the drain exception will tear this scope
                    -- down and the sibling will be cancelled before it can
                    -- flip the ref.
                    execDone <- Sem.new
                    sibling <- Conc.fork do
                        Sem.wait execDone
                        liftIO (writeIORef siblingDoneRef True)
                    -- Drive 'execGhci' on a dead process; the drains should
                    -- raise 'UnexpectedExit', which 'trySync' must catch
                    -- here rather than letting Ki tear down the scope.
                    execResult <- trySync (Process.exec gp "cmd" (\_ -> pure ()))
                    -- Release the sibling, then wait for it to run.
                    Sem.signal execDone
                    Conc.await sibling
                    pure execResult
        -- stopProcess flushes the buffered command+marker to a pipe whose
        -- read end is already closed, which raises ResourceVanished. The
        -- subprocess has long since exited; just swallow the cleanup error.
        _ <- (Right <$> stopProcess p) `catch` \(_ :: SomeException) -> pure (Left ())
        siblingDone <- readIORef siblingDoneRef
        siblingDone @?= True
        case result of
            Right _ -> assertFailure "expected execGhci to raise UnexpectedExit"
            Left _ -> pure ()
    ]

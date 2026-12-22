module Tricorder.Daemon.Ghci.Process
    ( Process (..)
    , Error (..)
    , UnexpectedExit (..)
    , with
    , waitForBannerOrFail
    , exec
    , drainUntil
    , interruptGhci
    , terminateProcess
    , collectResult
    , reload
    , add
    , unadd
    )
where

import Atelier.Effects.Conc (Conc)
import Atelier.Effects.Handles (BufferMode (..), Handle, Handles)
import Atelier.Effects.Log (Log)
import Atelier.Effects.Timeout (Timeout)
import Atelier.Time (AsRawUnit (..))
import Control.Concurrent.STM (TVar, modifyTVar', readTVar, retry, writeTVar)
import Data.Sequence ((|>))
import Data.Time.Units (Second)
import Effectful.Concurrent (Concurrent)
import Effectful.Concurrent.STM (atomically, newTVarIO)
import Effectful.Exception (finally, throwIO, trySync)

import Atelier.Effects.Conc qualified as Conc
import Atelier.Effects.Handles qualified as Handles
import Atelier.Effects.Log qualified as Log
import Atelier.Effects.Process.Group qualified as Process.Group
import Atelier.Effects.Timeout qualified as Timeout
import Atelier.FileSystem.Path qualified as Path
import Atelier.Process.Typed qualified as Process.Typed
import Data.Text qualified as T
import Effectful.Process qualified as Eff

import Tricorder.Daemon.Ghci.Config (Config (..))
import Tricorder.Daemon.Ghci.LoadResult (LoadResult (..))
import Tricorder.Daemon.Ghci.Loading (Loading)
import Tricorder.Daemon.Ghci.Result (parseProgressLine)
import Tricorder.Session.Command.RenderedCommand (RenderedCommand (..))

import Tricorder.Daemon.Ghci.Diagnostic qualified as Diagnostic
import Tricorder.Daemon.Ghci.InterruptDecision qualified as InterruptDecision
import Tricorder.Daemon.Ghci.LineParser qualified as LineParser
import Tricorder.Daemon.Ghci.Output qualified as Output
import Tricorder.Daemon.Ghci.Result qualified as Result
import Tricorder.Daemon.Ghci.Session.State qualified as Session (State)
import Tricorder.Daemon.Ghci.Session.State qualified as Session.State


-- | A handle to a running GHCi subprocess.
data Process = Process
    { stdin :: Handle
    , stdout :: Handle
    , stderr :: Handle
    , handle :: Process.Typed.Process Handle Handle Handle
    , stateVar :: TVar Session.State
    }


-- | Errors that can occur during GHCi process management.
data Error
    = StartupTimeout
    | UnexpectedExit UnexpectedExit
    | -- | The build command exited (or printed nothing parseable) before GHCi
      -- produced its version banner. The 'Text' is the captured stderr+stdout
      -- output so callers can surface a useful error (e.g. cabal's dependency
      -- resolution failure).
      StartupFailed Text
    deriving stock (Eq, Show)


instance Exception Error where
    displayException :: Error -> String
    displayException StartupTimeout = "GHCi timed out while starting"
    displayException (UnexpectedExit unexpected) =
        "Encountered error while waiting for command output from GHCi: " <> toString unexpected.errorMessage
    displayException (StartupFailed msg) = "Failed to start GHCi: " <> toString msg


data UnexpectedExit = MkUnexpectedExit
    { marker :: Text
    , errorMessage :: Text
    }
    deriving stock (Eq, Show)


-- | Set up the GHCi protocol on an already-started process and return its
-- handle together with the output captured during startup.
--
-- The spawn and group teardown are owned by 'withProcess'.
setupProcess
    :: ( Conc :> es
       , Concurrent :> es
       , Handles :> es
       , Log :> es
       , Timeout :> es
       )
    => Config
    -> Process.Typed.Process Handle Handle Handle
    -> (Loading -> Eff es ())
    -- ^ Called as each @[N of M] Compiling …@ line is streamed during the
    -- initial-build drain, so the UI can update the progress bar live
    -- instead of replaying everything once compilation finishes.
    -> (Process -> Eff es ())
    -- ^ @onReady@. Called once the 'Process' is constructed but before the
    -- banner wait and initial-build drain — so callers can register the process
    -- for interruption while the slow @cabal repl@ startup (dependency build
    -- and recompilation) is still in progress.
    -> Eff es (Process, [Text])
setupProcess config p onProgress onReady = do
    let inp = Process.Typed.getStdin p
        out = Process.Typed.getStdout p
        err = Process.Typed.getStderr p
    Handles.hSetBuffering inp LineBuffering
    Handles.hSetBuffering out LineBuffering
    Handles.hSetBuffering err LineBuffering

    -- Register the process for interruption before the (possibly slow) banner
    -- wait, so an interrupt during @cabal repl@ startup can terminate it.
    stateVar <- newTVarIO (Session.State.Idle 0)
    let ghciProcess =
            Process
                { stdin = inp
                , stdout = out
                , stderr = err
                , handle = p
                , stateVar = stateVar
                }
    onReady ghciProcess

    -- Send a blank line to kick GHCi into producing output
    Handles.hPutTextLn inp ""
    Handles.hFlush inp

    -- Wait for the version banner. We concurrently capture stderr so that if
    -- the build command exits before printing a banner (e.g. cabal's
    -- dependency resolution fails) we can surface its error output.
    waitForBannerOrFail config.startupTimeout.getAsRawUnit out err

    -- Send fixed setup commands (protocol requirements)
    Handles.hPutTextLn inp ":set prompt \"\""
    Handles.hPutTextLn inp ":set prompt-cont \"\""
    -- Send any caller-supplied extra setup commands
    for_ config.extraSetupCommands \c ->
        Handles.hPutTextLn inp c
    Handles.hFlush inp

    -- Sync: drain until marker 1 seen, then set counter to 2.
    -- Capture lines from both streams — the stderr output contains the initial
    -- compilation progress and any startup diagnostics. The line hook fires
    -- 'onProgress' for each "[N of M] Compiling …" line as it arrives, so the
    -- UI can update the progress bar live during the initial build.
    let marker1 = markerFor 1
        hook = progressLineHook onProgress
    sendSyncCommand inp marker1
    initialLines <- Conc.scoped do
        stdoutThread <- Conc.fork $ drainUntil out marker1 hook
        stderrThread <- Conc.fork $ drainUntil err marker1 hook
        stdoutLines <- Conc.await stdoutThread
        stderrLines <- Conc.await stderrThread
        pure (stdoutLines ++ stderrLines)
    atomically $ writeTVar stateVar (Session.State.Idle 2)

    pure (ghciProcess, initialLines)


-- | Run a GHCi @cabal repl@ session for the duration of @action@.
--
-- The session runs in its own process group, so the whole group is torn down on
-- exit; 'quitGhci' first asks GHCi to @:quit@ for a graceful shutdown. The
-- action receives the process handle and the output captured during startup.
-- See 'setupProcess' for the @onProgress@ and @onReady@ callbacks.
with
    :: (Conc :> es, Concurrent :> es, Eff.Process :> es, Handles :> es, Log :> es, Timeout :> es)
    => Config
    -> RenderedCommand stage
    -> Path.Absolute
    -> (Loading -> Eff es ())
    -> (Process -> Eff es ())
    -> (Process -> [Text] -> Eff es a)
    -> Eff es a
with config cmd dir onProgress onReady action =
    Process.Group.withTerm processConfig \p -> do
        (ghciProcess, initialLines) <- setupProcess config p onProgress onReady
        action ghciProcess initialLines `finally` quitGhci config ghciProcess
  where
    processConfig =
        Process.Typed.setStdin Process.Typed.createPipe
            $ Process.Typed.setStdout Process.Typed.createPipe
            $ Process.Typed.setStderr Process.Typed.createPipe
            $ Process.Typed.setWorkingDir (Path.toFilePath dir)
            $ Process.Typed.shell
            $ toString cmd.getRenderedCommand


-- | Execute a command in GHCi and return the combined stdout+stderr output
-- lines. The @onProgress@ callback fires for each @[N of M] Compiling …@ line
-- as it arrives, so reload/add/unadd progress is streamed live to the UI.
-- Pass @\\_ -> pure ()@ for commands that do not trigger compilation.
exec
    :: ( Conc :> es
       , Concurrent :> es
       , Handles :> es
       , Log :> es
       )
    => Process -> Text -> (Loading -> Eff es ()) -> Eff es [Text]
exec ghciProcess command onProgress = do
    n <- atomically do
        readTVar ghciProcess.stateVar >>= \case
            Session.State.Idle n -> writeTVar ghciProcess.stateVar (Session.State.Busy n) $> n
            Session.State.Busy _ -> retry
    doExec n `finally` atomically (writeTVar ghciProcess.stateVar (Session.State.Idle (n + 1)))
  where
    doExec n = do
        let marker = markerFor n
            hook = progressLineHook onProgress
        Handles.hPutTextLn ghciProcess.stdin command
        Handles.hFlush ghciProcess.stdin
        sendSyncCommand ghciProcess.stdin marker
        -- Scoped so that an exception from one drain (e.g. 'UnexpectedExit'
        -- when the underlying process is terminated mid-command) is
        -- contained here, re-raised by 'await', and caught by the caller's
        -- 'trySync'. Without 'scoped', Ki propagates the exception to the
        -- \*ambient* scope — typically the builder's listener scope — which
        -- tears down the whole builder loop instead of just failing this
        -- one command.
        (stdoutLines, stderrLines) <- Conc.scoped do
            stdoutThread <- Conc.fork $ drainUntil ghciProcess.stdout marker hook
            stderrThread <- Conc.fork $ drainUntil ghciProcess.stderr marker hook
            (,) <$> Conc.await stdoutThread <*> Conc.await stderrThread
        pure (stdoutLines ++ stderrLines)


-- | Interrupt the currently running GHCi command (if any).
--
-- If a command is in progress (state 'Busy n'), sends SIGINT to the GHCi
-- process group and re-writes /that command's own/ sync marker (@markerFor n@)
-- so the in-progress 'drainUntil', which is waiting for exactly that marker,
-- unblocks. The next command runs as @n + 1@ and waits for @markerFor (n + 1)@,
-- so any duplicate @markerFor n@ left in the buffers is skipped by 'drainUntil'
-- rather than mistaken for the next command's marker.
--
-- When GHCi is 'Idle' this is a true no-op: sending SIGINT and a sync marker to
-- an idle GHCi leaves leftover marker output in the buffers.
interruptGhci :: (Concurrent :> es, Eff.Process :> es, Handles :> es) => Process -> Eff es ()
interruptGhci ghciProcess = do
    decision <- atomically do
        s <- readTVar ghciProcess.stateVar
        let (s', d) = InterruptDecision.decide s
        writeTVar ghciProcess.stateVar s'
        pure d
    case decision of
        InterruptDecision.NoOpIdle -> pure ()
        InterruptDecision.SendInterruptFor n -> do
            Process.Group.interrupt ghciProcess.handle
            sendSyncCommand ghciProcess.stdin (markerFor n)


-- | Forcefully terminate a GHCi process and its whole group.
--
-- Stronger than 'interruptGhci': intended for one-shot processes (such as the
-- per-suite @cabal repl test:…@ used by the test runner) where SIGINT is
-- insufficient — test frameworks like @hspec@ and @tasty@ install SIGINT
-- handlers that finalise the current run rather than aborting it. Safe to call
-- from another thread while the session is running.
terminateProcess :: (Eff.Process :> es) => Process -> Eff es ()
terminateProcess ghciProcess =
    Process.Group.terminate ghciProcess.handle


-- | Ask GHCi to @:quit@ and wait briefly for it to exit cleanly, letting it
-- shut down gracefully before the enclosing 'withProcess' tears down the
-- group. Never throws.
quitGhci :: (Eff.Process :> es, Handles :> es, Timeout :> es) => Config -> Process -> Eff es ()
quitGhci config ghciProcess = do
    void $ trySync $ do
        Handles.hPutTextLn ghciProcess.stdin ":quit"
        Handles.hFlush ghciProcess.stdin
    void
        $ Timeout.with config.shutdownTimeout.getAsRawUnit (Process.Typed.waitExitCode ghciProcess.handle)


-- ---------------------------------------------------------------------------
-- Internal helpers

-- | Build the finish marker for counter value @n@.
markerFor :: Int -> Text
markerFor n = markerPrefix <> show n <> "~#"


-- | The prefix shared by all finish markers.
markerPrefix :: Text
markerPrefix = "#~TRI-FINISH-"


-- | Write the synchronisation Haskell statements to GHCi stdin.
--
-- After each user command, these cause GHCi to emit the finish marker on both
-- stdout and stderr, so 'drainUntil' knows when to stop.
--
-- The marker is emitted as two standalone, fully-qualified statements — one per
-- stream — using only 'System.IO.hPutStrLn'. This is deliberate: a
-- SIGINT-interrupted ':reload' empties GHCi's interactive scope, dropping the
-- implicit @import Prelude@, so bare names like @putStrLn@ (and even the @>>@
-- operator) fall out of scope. A marker built from those would /error/ instead
-- of printing — its marker would never appear and 'drainUntil' would block
-- forever waiting for it (the "stuck Building…" stall). Fully-qualified
-- 'System.IO.hPutStrLn' resolves via GHCi's implicit qualified imports even
-- with an emptied scope, so the marker survives an interrupt.
sendSyncCommand :: (Handles :> es) => Handle -> Text -> Eff es ()
sendSyncCommand h marker = do
    -- Use show to produce a valid Haskell string literal for the marker text.
    let markerLit = toText (show @String (toString marker)) -- e.g. "\"#~TRI-FINISH-3~#\""
    Handles.hPutTextLn h ("System.IO.hPutStrLn System.IO.stdout " <> markerLit)
    Handles.hPutTextLn h ("System.IO.hPutStrLn System.IO.stderr " <> markerLit)
    Handles.hFlush h


-- | Read lines from a handle until /this command's/ finish marker is seen (or
-- EOF).
--
-- Stops only on a line containing the exact @marker@ it was given. A line
-- carrying a /different/ finish marker — a stale leftover from a prior command
-- that was interrupted mid-flight — is skipped rather than matched, so it can
-- never make a later drain return prematurely (the "0 modules"/hang desync).
-- Each ordinary line is passed to @onLine@ as it arrives, so callers can stream
-- progress without waiting for the full drain to complete. Returns accumulated
-- non-marker lines in order. Throws 'UnexpectedExit' on EOF before the marker.
drainUntil :: (Handles :> es, Log :> es) => Handle -> Text -> (Text -> Eff es ()) -> Eff es [Text]
drainUntil h marker onLine = go mempty
  where
    go acc = do
        result <- trySync $ Handles.hGetLine h
        case result of
            Left ex -> do
                let accumulatedLines = T.intercalate "\n" $ toList acc
                    errorMessage =
                        T.intercalate
                            "\n"
                            [ "Reached EOF before reading marker from GHCi."
                            , "Was looking for marker '" <> marker <> "', but no such marker was found."
                            , ""
                            ]
                            <> if T.null accumulatedLines
                                then
                                    T.intercalate
                                        "\n"
                                        [ "GHCi returned no output before we reached what we believe is EOF."
                                        , "Got the following exception when attempting to read from GHCi:"
                                        , toText $ displayException ex
                                        ]
                                else
                                    T.intercalate
                                        "\n"
                                        [ "Accumulated output from GHCi so far:"
                                        , accumulatedLines
                                        ]
                Log.err errorMessage
                throwIO
                    $ UnexpectedExit
                    $ MkUnexpectedExit {marker, errorMessage}
            Right line
                | marker `T.isInfixOf` line -> pure $ toList acc
                -- A stale marker from an interrupted command: drop it, keep going.
                | markerPrefix `T.isInfixOf` line -> go acc
                | otherwise -> do
                    onLine line
                    go $ acc |> line


-- | Convert a 'GhciLoading' progress callback into a per-line hook suitable
-- for 'drainUntil'. Non-progress lines are ignored.
progressLineHook :: (Loading -> Eff es ()) -> Text -> Eff es ()
progressLineHook onProgress line = traverse_ onProgress (parseProgressLine line)


-- | Wait up to the given number of seconds for a GHCi version banner on
-- stdout, capturing stderr (and any non-banner stdout lines) in case the
-- build command fails before printing a banner.
--
-- Throws 'StartupFailed' with the captured output if stdout EOFs (the build
-- command exited) or 'StartupTimeout' if the banner never arrives.
waitForBannerOrFail
    :: ( Conc :> es
       , Concurrent :> es
       , Handles :> es
       , Timeout :> es
       )
    => Second -> Handle -> Handle -> Eff es ()
waitForBannerOrFail delay out err = do
    capturedVar <- newTVarIO ([] :: [Text])
    let captureLine line = atomically $ modifyTVar' capturedVar (line :)
        drainStderr = drainUntilEof err captureLine
        watchStdout = waitForBannerStdout out captureLine

    Conc.scoped do
        stderrThread <- Conc.fork drainStderr
        result <- Timeout.with delay $ trySync watchStdout
        case result of
            Just (Right ()) -> pure ()
            Just (Left ex) -> do
                -- stdout EOF before the banner: the build command exited. Wait
                -- for the stderr drain to reach EOF too (bounded, in case the
                -- pipe lingers) so we surface its *complete* output — e.g.
                -- cabal's dependency-resolution error — rather than whatever
                -- the drain happened to have read so far.
                _ <- Timeout.with (1 :: Second) (Conc.await stderrThread)
                captured <- atomically $ readTVar capturedVar
                throwIO $ StartupFailed $ fromMaybe (startupExitedMessage ex) (renderCapturedLines captured)
            Nothing -> do
                captured <- atomically $ readTVar capturedVar
                throwIO $ maybe StartupTimeout StartupFailed (renderCapturedLines captured)


waitForBannerStdout :: (Handles :> es) => Handle -> (Text -> Eff es ()) -> Eff es ()
waitForBannerStdout h captureLine = go
  where
    isVersionLine :: Text -> Bool
    isVersionLine line =
        let stripped = LineParser.stripAnsi line
        in  "GHCi, version " `T.isInfixOf` stripped
                || "GHCJSi, version " `T.isInfixOf` stripped
                || "Clashi, version " `T.isInfixOf` stripped

    go = do
        result <- trySync $ Handles.hGetLine h
        case result of
            Left ex -> throwIO ex
            Right line ->
                if isVersionLine line
                    then
                        pure ()
                    else do
                        captureLine line
                        go


drainUntilEof :: (Handles :> es) => Handle -> (Text -> Eff es ()) -> Eff es ()
drainUntilEof h onLine = go
  where
    go = do
        result <- trySync $ Handles.hGetLine h
        case result of
            Left _ -> pure ()
            Right line -> onLine line >> go


-- | Render the captured (reverse-order) output lines into an error message,
-- stripping ANSI escapes and dropping blank lines. Returns 'Nothing' when
-- nothing useful remains, so callers can fall back to a generic message.
renderCapturedLines :: [Text] -> Maybe Text
renderCapturedLines capturedRev =
    let cleaned = filter (not . T.null . T.strip) (map LineParser.stripAnsi (reverse capturedRev))
    in  if null cleaned then Nothing else Just (T.intercalate "\n" cleaned)


-- | Fallback message when the build command exited before the banner without
-- printing anything we could capture.
startupExitedMessage :: SomeException -> Text
startupExitedMessage ex =
    "Build command exited before GHCi started: " <> toText (displayException ex)


-- | Parse already-drained GHCi output lines into a 'LoadResult', fetching the
-- current module list via @:show modules@.
--
-- Progress is emitted live by 'drainUntil' as lines arrive, so no replay
-- callback is needed here — this function only assembles the final result.
collectResult
    :: (Conc :> es, Concurrent :> es, Handles :> es, Log :> es)
    => Process
    -> [Text]
    -> Path.Absolute
    -> Eff es LoadResult
collectResult process lines' projectRoot = do
    let noProgress = \_ -> pure ()
    moduleLines <- exec process ":show modules" noProgress
    targetLines <- exec process ":show targets" noProgress
    let result =
            Result.collectResult
                projectRoot
                lines'
                (Output.parseShowModules moduleLines)
                (Output.parseShowTargets targetLines)
    -- A failed load with no located error produces only the synthetic
    -- 'unattributedFailure'. The parsed diagnostics tell the user nothing in
    -- that case, so log the raw GHCi output — it's the only way to see what
    -- actually went wrong, and the synthetic diagnostic points here.
    when (any (== Diagnostic.unattributedFailure) result.diagnostics)
        $ Log.info
        $ "GHCi reported a failed load with no located error. Full GHCi output:\n"
            <> T.unlines lines'
    pure result


-- | Execute @:reload@ and return the assembled 'LoadResult'. Progress events
-- fire live via @onProgress@ as each @[N of M] Compiling …@ line is read.
reload
    :: (Conc :> es, Concurrent :> es, Handles :> es, Log :> es)
    => Process
    -> Path.Absolute
    -> (Loading -> Eff es ())
    -> Eff es LoadResult
reload process projectRoot onProgress = do
    reloadLines <- exec process ":reload" onProgress
    collectResult process reloadLines projectRoot


-- | Execute @:add@ for the given file and return the assembled 'LoadResult'.
-- Progress events fire live via @onProgress@ as compilation proceeds.
add
    :: (Conc :> es, Concurrent :> es, Handles :> es, Log :> es)
    => Process
    -> Path.Any -- the file to :add
    -> Path.Absolute -- projectRoot
    -> (Loading -> Eff es ())
    -> Eff es LoadResult
add process filePath projectRoot onProgress = do
    addLines <- exec process (":add " <> toText filePath) onProgress
    collectResult process addLines projectRoot


-- | Execute @:unadd@ for the given module and return the assembled
-- 'LoadResult'. Progress events fire live via @onProgress@ as compilation
-- proceeds.
unadd
    :: (Conc :> es, Concurrent :> es, Handles :> es, Log :> es)
    => Process
    -> Text -- the module name to :unadd
    -> Path.Absolute -- projectRoot
    -> (Loading -> Eff es ())
    -> Eff es LoadResult
unadd process moduleName projectRoot onProgress = do
    unaddLines <- exec process (":unadd " <> moduleName) onProgress
    collectResult process unaddLines projectRoot

module Tricorder.CLI.Daemon
    ( startDaemon
    , stopDaemon
    , restartDaemon
    , waitForDaemon
    )
where

import Atelier.Effects.Daemons.Process (Daemons)
import Atelier.Effects.Delay (Delay)
import Atelier.Effects.Env (Env)
import Atelier.Effects.Handles (Handles)
import Atelier.Effects.Timeout (Timeout)
import Atelier.Time (Millisecond, Second)
import Effectful.Exception (trySync)
import Effectful.FileSystem (FileSystem)
import Effectful.NonDet (OnEmptyPolicy (..), emptyEff, runNonDet)
import Effectful.Reader.Static (Reader, ask)
import Effectful.Writer.Static.Local (runWriter, tell)
import Tricorder.API.IfThereArePendingQueries (IfThereArePendingQueries)
import Prelude hiding (force)

import Atelier.Effects.Daemons.Process qualified as Daemons
import Atelier.Effects.Delay qualified as Delay
import Atelier.Effects.Env qualified as Env
import Atelier.Effects.Timeout qualified as Timeout
import Atelier.FileSystem.File qualified as File
import Atelier.FileSystem.Path qualified as Path
import Effectful.Reader.Static qualified as Reader
import Tricorder.API.Command qualified as API.Command
import Tricorder.API.Daemon.Command qualified as API.Daemon
import Tricorder.API.IfThereArePendingQueries qualified as IfThereArePendingQueries

import Tricorder.Runtime.LogPath (LogPath (..))
import Tricorder.Runtime.PidFile (PidFile (..))
import Tricorder.Runtime.SocketPath (SocketPath (..))
import Tricorder.Socket.Client (isDaemonReady, isDaemonRunning, requestShutdown)
import Tricorder.Socket.UnixSocket (UnixSocket)

import Tricorder.Daemon.PidFileLock qualified as PidFileLock


-- | Start the daemon as a new, detached process.
--
-- We re-execute ourselves with @daemon run@ rather than forking: forking a
-- multi-threaded process crashes the child on macOS as soon as it touches
-- Objective-C. The new process gets its own session, reads nothing from
-- stdin, and appends its output to the log file. It claims the PID file
-- itself, so callers should poll with 'waitForDaemon' for readiness.
startDaemon
    :: ( Daemons :> es
       , Env :> es
       , FileSystem :> es
       , Reader LogPath :> es
       )
    => Eff es ()
startDaemon = do
    LogPath logPath <- Reader.ask
    truncateLog logPath
    Daemons.daemonizeTo (Just logPath)
        $ API.Command.toArgs
        $ API.Command.Daemon API.Daemon.Run


-- | Attempts to stop the daemon in progressively more forceful ways.
-- 1. First attempts to make the daemon stop using the API.
-- 2. Then attempts to stop the daemon by sending `SIGKILL` to its process.
stopDaemon
    :: ( Daemons :> es
       , Delay :> es
       , FileSystem :> es
       , Handles :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , Timeout :> es
       , UnixSocket :> es
       )
    => IfThereArePendingQueries -> Eff es (Either [Text] Text)
stopDaemon force = do
    SocketPath sockPath <- ask
    pidFile <- ask
    res <-
        runWriter @[Text]
            $ fmap rightToMaybe
            $ runNonDet OnEmptyKeep
            $ requestStop sockPath pidFile
                <|> sendKill pidFile
    case res of
        (Just r, _) -> pure $ Right r
        (Nothing, es) -> pure $ Left es
  where
    timeoutDelay :: Second = case force of
        IfThereArePendingQueries.DontWait -> 3
        IfThereArePendingQueries.Wait -> 6
    requestStop sockPath pidFile = do
        timeout1second (requestShutdown force sockPath) >>= \_ -> do
            didStop <- fmap isJust $ Timeout.with timeoutDelay $ waitForStop pidFile
            if didStop
                then pure "Daemon stopped."
                else do
                    tell ["Daemon did not stop as requested."]
                    emptyEff

    sendKill pidFile = do
        timeout1second (Daemons.forceKillAndWait pidFile) >>= \case
            Nothing -> pure "Daemon stopped with SIGKILL."
            Just ex -> do
                tell ["Daemon did not respond to SIGKILL: " <> show ex]
                emptyEff

    timeout1second = fmap (join . fmap rightToMaybe) . Timeout.with (1 :: Second)

    waitForStop :: forall es'. (Delay :> es', FileSystem :> es') => PidFile -> Eff es' ()
    waitForStop pidFile = fix \rec -> do
        running <- PidFileLock.isLocked pidFile
        if running
            then do
                Delay.wait (500 :: Millisecond)
                rec
            else
                pure ()


-- | Restart the daemon: stop it (if running) and then start a fresh instance.
-- Returns the outcome of the stop attempt, or 'Nothing' if the daemon was not
-- running. The daemon is started unconditionally afterwards, mirroring the
-- @restart@ subcommand.
restartDaemon
    :: ( Daemons :> es
       , Delay :> es
       , Env :> es
       , FileSystem :> es
       , Handles :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , Timeout :> es
       , UnixSocket :> es
       )
    => IfThereArePendingQueries
    -> Eff es (Maybe (Either [Text] Text))
restartDaemon force = do
    running <- isDaemonRunning
    res <- if running then Just <$> stopDaemon force else pure Nothing
    startDaemon
    pure res


-- | Poll until the daemon binds to the socket, giving up after roughly
-- ten seconds. Returns 'True' once the socket is accepting connections.
--
-- We poll the socket rather than the PID file for two reasons: the daemon
-- writes its PID /before/ it binds the socket (a client connecting in that
-- window gets a "connection refused" error), and right after forking the PID
-- file may not exist yet — so the PID is not a reliable readiness signal either
-- way.
waitForDaemon
    :: ( Delay :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => Eff es Bool
waitForDaemon = do
    SocketPath sockPath <- ask
    go sockPath maxAttempts
  where
    -- 50 attempts × 200ms ≈ 10s
    maxAttempts = 50 :: Int
    go _ 0 = pure False
    go sockPath n = do
        ready <- isDaemonReady sockPath
        if ready
            then
                pure True
            else do
                Delay.wait (200 :: Millisecond)
                go sockPath (n - 1)


noTruncateVarName :: String
noTruncateVarName = "TRICORDER_NO_LOG_TRUNCATE"


truncateLog
    :: (Env :> es, FileSystem :> es)
    => Path.Absolute -> Eff es ()
truncateLog path = do
    doTruncate <- (\x -> x == Nothing || x == Just "0") <$> Env.lookup noTruncateVarName
    when doTruncate do
        void $ trySync $ File.write path ("" :: ByteString)

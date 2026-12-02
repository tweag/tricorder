module Tricorder.Socket.Client
    ( queryStatus
    , queryStatusWait
    , queryWatch
    , Restarting (..)
    , queryDiagnostic
    , requestShutdown
    , isDaemonRunning
    , isDaemonReady
    )
where

import Atelier.Effects.Daemons.Forking (Daemons)
import Atelier.Effects.Delay (Delay)
import Atelier.Effects.Handles (Handle, Handles)
import Atelier.FileSystem.Path (Path)
import Atelier.Time (Millisecond)
import Data.Aeson (decode, eitherDecode, encode)
import Effectful (inject)
import Effectful.Exception (catchJust, trySync)
import Effectful.Reader.Static (Reader, ask)
import Effectful.State.Static.Shared (evalState, get, modify, put)
import System.IO.Error (isEOFError)
import Tricorder.API.IfThereArePendingQueries (IfThereArePendingQueries)
import Prelude hiding (force)

import Atelier.Effects.Daemons.Forking qualified as Daemons
import Atelier.Effects.Delay qualified as Delay
import Atelier.Effects.Handles qualified as Handles
import Data.ByteString.Lazy qualified as BSL
import Tricorder.API.IfThereArePendingQueries qualified as IfThereArePendingQueries

import Tricorder.Runtime.PidFile (PidFile)
import Tricorder.Socket.Protocol
    ( ClientMessage (..)
    , DiagnosticQuery (..)
    , Query (..)
    , StatusQuery (..)
    , Waiters (..)
    )
import Tricorder.Socket.UnixSocket (UnixSocket, withConnection)

import Tricorder.Build.Diagnostic qualified as Build (Diagnostic)
import Tricorder.Build.State qualified as Build (State)
import Tricorder.Version qualified as Version


-- | Query the current build status (non-blocking).
queryStatus
    :: (Handles :> es, Path path, UnixSocket :> es)
    => path
    -> Eff es (Either Text Build.State)
queryStatus sockPath = withConnection sockPath \h -> do
    sendQuery h (Status (StatusQuery {awaitDone = False}))
    receiveState h


-- | Query the build status, blocking until the current build cycle completes.
queryStatusWait
    :: (Handles :> es, Path path, UnixSocket :> es)
    => path
    -> Eff es (Either Text Build.State)
queryStatusWait sockPath = withConnection sockPath \h -> do
    sendQuery h (Status (StatusQuery {awaitDone = True}))
    receiveState h


data Restarting = Restarting


-- | Connect and stream build updates, calling the handler after each completed build.
-- Retries automatically when the connection is lost or the daemon is restarting.
--
-- A transient drop is tolerated for a few attempts before giving up. While
-- @isRestarting@ reports 'True' (a restart we initiated is in flight) the retry
-- budget is ignored and reconnection continues indefinitely, so the watch
-- survives the gap between stopping the old daemon and the new one binding its
-- socket.
queryWatch
    :: forall path es
     . (Delay :> es, Handles :> es, Path path, UnixSocket :> es)
    => path
    -> Eff es Bool
    -- ^ Whether a restart is currently in progress.
    -> (Either Restarting Build.State -> Eff es ())
    -> Eff es ()
queryWatch sockPath isRestarting handler = evalState retryLimit retryLoop
  where
    retryLimit = 3 :: Int
    retryLoop = do
        retries <- get @Int
        keepGoing <- if retries > 0 then pure True else inject isRestarting
        when keepGoing do
            void $ trySync $ withConnection sockPath \h -> sendQuery h Watch >> loop h
            Delay.wait (500 :: Millisecond)
            when (retries > 0) $ modify $ subtract 1
            retryLoop

    loop h = do
        mLine <-
            catchJust
                (\e -> if isEOFError e then Just e else Nothing)
                (Just <$> Handles.hGetLine h)
                (\_ -> pure Nothing)
        case mLine of
            Nothing -> inject $ handler (Left Restarting)
            Just line ->
                case decode (BSL.fromStrict (encodeUtf8 (toText line))) of
                    Nothing -> pure ()
                    Just state -> do
                        put retryLimit
                        inject (handler (Right state)) >> loop h


-- | Fetch the full body of a single diagnostic by 1-based index.
queryDiagnostic
    :: (Handles :> es, Path path, UnixSocket :> es)
    => path
    -> Int
    -> Eff es (Either Text Build.Diagnostic)
queryDiagnostic sockPath idx = withConnection sockPath \h -> do
    sendQuery h (DiagnosticAt (DiagnosticQuery {index = idx}))
    line <- Handles.hGetLine h
    case eitherDecode (BSL.fromStrict (encodeUtf8 (toText line))) of
        Left err -> pure $ Left (toText err)
        Right d -> pure $ Right d


requestShutdown
    :: (Handles :> es, Path path, UnixSocket :> es)
    => IfThereArePendingQueries -> path -> Eff es (Either Text ())
requestShutdown force sockPath = withConnection sockPath \h -> do
    sendQuery h $ Quit waiters
    line <- Handles.hGetLine h
    if eitherDecode (BSL.fromStrict (encodeUtf8 line)) == Right True
        then
            pure $ Right ()
        else
            pure $ Left "Failed to request shutdown"
  where
    waiters = case force of
        IfThereArePendingQueries.DontWait -> IgnoreWaiters
        IfThereArePendingQueries.Wait -> WaitForWaiters


isDaemonRunning :: (Daemons :> es, Reader PidFile :> es) => Eff es Bool
isDaemonRunning = do
    pidFile <- ask
    Daemons.isRunning pidFile


-- | Check whether the daemon socket is bound and accepting connections.
--
-- The PID file can appear before the daemon has bound its socket, so a
-- running process is not enough to guarantee a client can connect. This opens
-- (and immediately closes) a throwaway connection and reports whether it
-- succeeded.
isDaemonReady :: (Path path, UnixSocket :> es) => path -> Eff es Bool
isDaemonReady sockPath =
    either (const False) (const True)
        <$> trySync (withConnection sockPath \_ -> pass)


-- internals

sendQuery :: (Handles :> es) => Handle -> Query -> Eff es ()
sendQuery h q = Handles.hPutLBsLn h $ encode ClientMessage {clientVersion = Version.gitHash, payload = q}


receiveState :: (Handles :> es) => Handle -> Eff es (Either Text Build.State)
receiveState h = do
    line <- Handles.hGetLine h
    case eitherDecode (BSL.fromStrict (encodeUtf8 (toText line))) of
        Left err -> pure $ Left (toText err)
        Right state -> pure $ Right state

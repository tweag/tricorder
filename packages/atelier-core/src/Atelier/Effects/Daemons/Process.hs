-- | An effect for managing detached daemon processes via PID files.
--
-- Spawns daemons as proper separately invoked programs of the running
-- executable.
module Atelier.Effects.Daemons.Process
    ( Daemons
    , daemonize
    , daemonizeTo
    , forceKillAndWait
    , isRunning
    , run
    )
where

import Effectful (Effect, IOE)
import Effectful.Dispatch.Dynamic (interpret_)
import Effectful.Environment (Environment)
import Effectful.Exception (bracket, throwIO, trySync)
import Effectful.FileSystem (FileSystem)
import Effectful.FileSystem.IO (openFile)
import Effectful.Process (Process)
import Effectful.TH (makeEffect)
import System.IO.Error (userError)

import Atelier.Process.Typed qualified as Process.Typed
import Data.ByteString.Char8 qualified as B8
import Effectful.Environment qualified as Environment
import System.IO qualified as IO
import System.Posix qualified as Fd
import System.Posix qualified as Posix
import System.Posix.IO.ByteString qualified as FdBS

import Atelier.Effects.Conc (Conc)
import Atelier.Effects.Daemons.PidFile (PidFile (..))
import Atelier.FileSystem.Path (Path)

import Atelier.Effects.Conc qualified as Conc
import Atelier.FileSystem.File qualified as File
import Atelier.FileSystem.Path qualified as Path


data Daemons :: Effect where
    DaemonizeTo
        :: (Path logPath)
        => Maybe logPath
        -- ^ Optional log file to write @stderr@ and @stdout@ to.
        -> [String]
        -- ^ Arguments to pass to the daemonized executable.
        -> Daemons m ()
    ForceKillAndWait :: PidFile -> Daemons m (Either SomeException ())
    IsRunning :: PidFile -> Daemons m Bool


makeEffect ''Daemons


daemonize :: (Daemons :> es) => [String] -> Eff es ()
daemonize = daemonizeTo (Nothing :: Maybe Path.Absolute)


run
    :: ( Conc :> es
       , Environment :> es
       , FileSystem :> es
       , IOE :> es
       , Process :> es
       )
    => Eff (Daemons : es) a -> Eff es a
run = interpret_ \case
    DaemonizeTo mLogPath args -> do
        self <- Environment.getExecutablePath
        out <-
            case mLogPath of
                Nothing -> pure Process.Typed.nullStream
                Just logPath -> do
                    handle <- openFile (Path.toFilePath logPath) AppendMode
                    pure $ Process.Typed.useHandleClose handle
        -- Not 'Process.withProcessGroup': that kills the daemon when the CLI
        -- exits and cancels the reaper thread below.
        let process =
                Process.Typed.setNewSession True
                    $ Process.Typed.setCloseFds True
                    $ Process.Typed.setStderr out
                    $ Process.Typed.setStdout out
                    $ Process.Typed.setStdin Process.Typed.nullStream
                    $ Process.Typed.proc self args
        daemon <- Process.Typed.startProcess process
        -- Reap the daemon if it exits while we are still alive. Cancelling
        -- this wait when we exit leaves the daemon running.
        void $ Conc.fork $ void $ Process.Typed.waitExitCode daemon
    ForceKillAndWait (PidFile pidFile) -> trySync do
        pid <- File.read pidFile
        case readMaybe pid of
            Just p -> liftIO $ Posix.signalProcess Posix.sigKILL p
            Nothing -> throwIO $ userError $ "Could not read pid in pid file: " <> pid
    IsRunning (PidFile pidFile) -> do
        let fp = Path.toFilePath pidFile
        dfe <- File.exists pidFile
        if dfe
            then do
                (pid, ml) <- bracket
                    (liftIO $ Fd.openFd fp Fd.ReadWrite Fd.defaultFileFlags)
                    (liftIO . Fd.closeFd)
                    \fd -> do
                        -- Is there an *incompatible* lock on the pidfile?
                        ml <- liftIO $ Fd.getLock fd (Fd.WriteLock, IO.AbsoluteSeek, 0, 0)
                        pid <- liftIO $ FdBS.fdRead fd 100 >>= \x -> return (B8.unpack x)
                        pure (pid, ml)

                case ml of
                    Nothing -> do
                        pid' <- liftIO Posix.getProcessID
                        pure $ readMaybe pid == Just pid'
                    Just _ ->
                        -- There is an incompatible lock, so we have to assume it
                        -- is locked by the desired process.
                        pure True
            else pure False

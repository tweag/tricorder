{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TypeFamilies #-}

-- |
-- Module      : Atelier.Daemons
-- Description : Effect for spawning and managing daemons.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
-- Portability : portable
--
-- An effect for managing detached daemon processes via PID files.
--
-- Notably, this effect spawns daemons as proper separately invoked programs
-- instead of merely forking them off the running program.
module Atelier.Daemons
    ( Daemons
    , daemonize
    , daemonizeTo
    , daemonizeProgramTo
    , forceKillAndWait
    , isRunning
    , run
    )
where

import Atelier.FileSystem.Path (Path)
import Control.Exception (throwIO, try)
import Effectful (Dispatch (..), DispatchOf, Effect, IOE, runEff)
import Effectful.Concurrent (runConcurrent)
import Effectful.Dispatch.Static
    ( SideEffects (..)
    , StaticRep
    , evalStaticRep
    , getStaticRep
    , unsafeEff_
    )
import Effectful.FileSystem (runFileSystem)
import System.IO.Error (userError)

import Atelier.FileSystem.Path qualified as Path
import Atelier.FileSystem.Path.Internal qualified as Path.Internal
import Control.Concurrent qualified as Concurrent
import System.Environment qualified as Environment
import System.IO qualified as IO
import System.Process.Typed qualified as Process.Typed

import Atelier.Daemons.KillProcess (killProcess)
import Atelier.Daemons.PidFile (PidFile (..))

import Atelier.Daemons.PidFile qualified as PidFile


data Daemons :: Effect


type instance DispatchOf Daemons = Static 'WithSideEffects


data instance StaticRep Daemons = Daemons


-- | Run the current executable as a new, separate process with the passed
-- arguments.
--
-- You are responsible for managing the 'PidFile' used by the daemon,
-- 'forceKillAndWait' and 'isRunning'. It is expected that the daemon will
-- create and lock the 'PidFile' when it starts. The 'PidFile' contains just
-- the pid of the daemon's running process.
daemonize :: (Daemons :> es) => [String] -> Eff es ()
daemonize = daemonizeTo (Nothing :: Maybe Path.Absolute)


-- | Run the current executable as a new, separate process with the passed
-- arguments, with an optional file path to write @stderr@ and @stdout@ to.
--
-- You are responsible for managing the 'PidFile' used by the daemon,
-- 'forceKillAndWait' and 'isRunning'. It is expected that the daemon will
-- create and lock the 'PidFile' when it starts. The 'PidFile' contains just
-- the pid of the daemon's running process.
daemonizeTo
    :: ( Daemons :> es
       , Path logPath
       )
    => Maybe logPath -> [String] -> Eff es ()
daemonizeTo mLogPath args = do
    program <- Path.Internal.UnsafeMkAbsolute <$> unsafeEff_ Environment.getExecutablePath
    daemonizeProgramTo program mLogPath args


-- | Run the program specified by the absolute path @program@ as a new,
-- separate process with the passed arguments, with an optional file path to
-- write @stderr@ and @stdout@ to.
--
-- You are responsible for managing the 'PidFile' used by the daemon,
-- 'forceKillAndWait' and 'isRunning'. It is expected that the daemon will
-- create and lock the 'PidFile' when it starts. The 'PidFile' contains just
-- the pid of the daemon's running process.
daemonizeProgramTo
    :: (Daemons :> es, Path logPath) => Path.Absolute -> Maybe logPath -> [String] -> Eff es ()
daemonizeProgramTo program mLogPath args = do
    _ :: StaticRep Daemons <- getStaticRep
    unsafeEff_ do
        out <-
            case mLogPath of
                Nothing -> pure Process.Typed.nullStream
                Just logPath -> do
                    handle <- IO.openFile (Path.toFilePath logPath) IO.AppendMode
                    pure $ Process.Typed.useHandleClose handle
        -- Not 'Process.withProcessGroup': that kills the daemon when the CLI
        -- exits and cancels the reaper thread below.
        let process =
                Process.Typed.setNewSession True
                    $ Process.Typed.setCloseFds True
                    $ Process.Typed.setStderr out
                    $ Process.Typed.setStdout out
                    $ Process.Typed.setStdin Process.Typed.nullStream
                    $ Process.Typed.proc (Path.toFilePath program) args
        daemon <- Process.Typed.startProcess process
        -- Reap the daemon if it exits while we are still alive. Cancelling
        -- this wait when we exit leaves the daemon running.
        void $ Concurrent.forkIO $ void $ Process.Typed.waitExitCode daemon


forceKillAndWait :: (Daemons :> es) => PidFile -> Eff es (Either SomeException ())
forceKillAndWait (PidFile pidFile) = do
    _ :: StaticRep Daemons <- getStaticRep
    unsafeEff_ $ try do
        pid <- IO.readFile $ Path.toFilePath pidFile
        case readMaybe pid of
            Just p -> do
                killProcess p
                wasUnlocked <-
                    runEff
                        $ runConcurrent
                        $ runFileSystem
                        $ PidFile.waitUntilUnlocked 2_000_000
                        $ PidFile pidFile
                unless wasUnlocked
                    $ throwIO
                    $ userError
                    $ "Process failed to release pid file lock before timeout: " <> pid
            Nothing ->
                throwIO $ userError $ "Could not read pid in pid file: " <> pid


isRunning :: (Daemons :> es) => PidFile -> Eff es Bool
isRunning pidFile = do
    _ :: StaticRep Daemons <- getStaticRep
    unsafeEff_ $ runEff $ runFileSystem $ PidFile.isLocked pidFile


run :: (IOE :> es) => Eff (Daemons : es) a -> Eff es a
run = evalStaticRep Daemons

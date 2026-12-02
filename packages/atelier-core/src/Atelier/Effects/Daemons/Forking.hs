-- | An effect for managing detached daemon processes via PID files.
--
-- Backed by the @daemons@ package.
--
-- Forking a multi-threaded process can have unintented consequences,
-- especially on MacOS. If you need to spawn daemons of multi-threaded
-- processes, see "Atelier.Effects.Posix.Daemons.Process".
module Atelier.Effects.Daemons.Forking
    ( Daemons
    , daemonize
    , daemonizeTo
    , isRunning
    , forceKillAndWait
    , run
    )
where

import Effectful (Dispatch (..), DispatchOf, Effect, IOE, Limit (..), Persistence (..))
import Effectful.Dispatch.Static
    ( SideEffects (..)
    , StaticRep
    , concUnliftIO
    , evalStaticRep
    , getStaticRep
    , unsafeEff
    , unsafeEff_
    )
import Effectful.Exception (trySync)
import System.Posix.Daemon (Redirection (..))

import System.Posix.Daemon qualified as Daemons

import Atelier.Effects.Daemons.PidFile (PidFile (..))

import Atelier.FileSystem.Path qualified as Path


-- | Effect for managing detached daemon processes.
data Daemons :: Effect


type instance DispatchOf Daemons = Static 'WithSideEffects


data instance StaticRep Daemons = Daemons


-- | Daemonize the given program, ensuring it is cleanly separated from the
-- spawning process.
daemonize :: (Daemons :> es) => PidFile -> Eff es () -> Eff es ()
daemonize = daemonizeTo Nothing


daemonizeTo :: (Daemons :> es) => Maybe Path.Absolute -> PidFile -> Eff es () -> Eff es ()
daemonizeTo logFilePath (PidFile pidFile) program = do
    Daemons <- getStaticRep
    unsafeEff \env ->
        concUnliftIO env Persistent Unlimited \unlift -> do
            Daemons.runDetached
                (Just $ Path.toFilePath pidFile)
                (maybe DevNull (ToFile . Path.toFilePath) logFilePath)
                $ unlift program


-- | Check whether a daemon is running for the provided PID file.
isRunning :: (Daemons :> es) => PidFile -> Eff es Bool
isRunning (PidFile pidFile) = do
    Daemons <- getStaticRep
    unsafeEff_ $ Daemons.isRunning $ Path.toFilePath pidFile


-- | Kill the daemon associated with the provided PID file using `SIGKILL`.
forceKillAndWait :: (Daemons :> es) => PidFile -> Eff es (Either SomeException ())
forceKillAndWait (PidFile pidFile) = do
    Daemons <- getStaticRep
    trySync $ unsafeEff_ $ Daemons.brutalKill $ Path.toFilePath pidFile


run :: (IOE :> es) => Eff (Daemons : es) a -> Eff es a
run = evalStaticRep Daemons

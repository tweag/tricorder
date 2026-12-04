module Atelier.Effects.Process.Group
    ( withTerm
    , withWait
    , interrupt
    , terminate
    )
where

import Atelier.Process.Typed (Pid, Process, ProcessConfig, TypedProcess)
import Effectful.Dispatch.Static (StaticRep, getStaticRep, unsafeEff_)
import Effectful.Exception (IOException, bracket, catch, trySync)
import System.Posix.Signals (sigTERM, signalProcessGroup)

import Atelier.Process.Typed qualified as Process.Typed
import System.Process qualified as System


-- | Run a process in its own process group, terminating the /whole group/ — the
-- process and every descendant it spawned — when the body returns or throws.
--
-- Cleanup is guaranteed even if the process has already exited. The body may
-- share the handle so another thread can 'terminateProcessGroup' it early.
--
-- Analogous to 'Atelier.Process.Typed.withProcessTerm'.
withTerm
    :: (TypedProcess :> es)
    => ProcessConfig i o e
    -> (Process i o e -> Eff es a)
    -> Eff es a
withTerm cfg body =
    bracket acquire release (\(p, _) -> body p)
  where
    acquire = do
        p <- Process.Typed.startProcess $ Process.Typed.setCreateGroup True cfg
        pgid <- Process.Typed.getPid p
        pure (p, pgid)
    release (p, pgid) = tearDownGroup pgid p


-- | Run a process in its own process group, terminating the /whole group/ — the
-- process and every descendant it spawned — when the body throws. This
-- function waits for the spawned process to terminate before returning, even
-- when the body has already returned.
--
-- Cleanup is guaranteed even if the process has already exited. The body may
-- share the handle so another thread can 'terminateProcessGroup' it early.
--
-- Analogous to 'Atelier.Process.Typed.withProcessWait'.
withWait :: (TypedProcess :> es) => ProcessConfig i o e -> (Process i o e -> Eff es a) -> Eff es a
withWait cfg body = withTerm cfg \p -> body p <* Process.Typed.waitExitCode p


-- | SIGTERM the group (if its id is known), then best-effort reap the leader.
tearDownGroup :: (TypedProcess :> es) => Maybe Pid -> Process i o e -> Eff es ()
tearDownGroup pgid p = do
    maybe (pure ()) signalProcessGroupTerm pgid
    void $ trySync $ Process.Typed.stopProcess p


-- | Send SIGTERM to the given process group. Internal.
signalProcessGroupTerm :: (TypedProcess :> es) => Pid -> Eff es ()
signalProcessGroupTerm pid = do
    _ :: StaticRep TypedProcess <- getStaticRep
    unsafeEff_ (signalProcessGroup sigTERM pid) `catch` \(_ :: IOException) -> pure ()


-- | Send SIGINT to the process's group. Requires @'setCreateGroup' True@.
interrupt :: (TypedProcess :> es) => Process i o e -> Eff es ()
interrupt process = do
    _ :: StaticRep TypedProcess <- getStaticRep
    unsafeEff_ $ System.interruptProcessGroupOf $ Process.Typed.unsafeProcessHandle process


-- | Terminate a running process and its /whole group/ immediately. Use this to
-- abort a process started with 'withProcessGroup' from another thread — for
-- children that trap SIGINT, where 'interruptProcessGroup' is not enough.
terminate :: (TypedProcess :> es) => Process i o e -> Eff es ()
terminate p = do
    pgid <- Process.Typed.getPid p
    tearDownGroup pgid p

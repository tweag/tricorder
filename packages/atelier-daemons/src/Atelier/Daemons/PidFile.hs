{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE MultiWayIf #-}

-- |
-- Module      : Atelier.Daemons.PidFile
-- Description : Type for tracking, claiming and inspecting pid files.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
-- Portability : portable
--
-- A 'PidFile' is a file containing the process ID of a process, and is
-- potentially locked by that running process to signify that the process is
-- running. A 'PidFile' signifies that the process ID in the 'PidFile' is for a
-- process which has since stopped, and the noted process ID in the file might
-- be for another process entirely that was started after the 'PidFile' was
-- initially created, locked, and subsequently unlocked.
module Atelier.Daemons.PidFile
    ( PidFile (..)
    , claim
    , isLocked
    , waitUntilUnlocked
    )
where

import Control.Exception (bracket, catch, ioError, onException)
import Effectful.Concurrent (Concurrent, threadDelay)
import Effectful.Dispatch.Static (StaticRep, getStaticRep, unsafeEff_)
import Effectful.FileSystem (FileSystem)
import Effectful.Reader.Static (Reader)
import System.IO.Error (isAlreadyInUseError)

import Atelier.FileSystem.File qualified as File
import Atelier.FileSystem.Path qualified as Path
import Effectful.Reader.Static qualified as Reader
import Foreign.StablePtr qualified as StablePtr
import GHC.IO.Handle.Lock qualified as Lock
import System.IO qualified as IO
import System.Process qualified as Process


-- | The path to a daemon's PID file, used to track and control it.
newtype PidFile = PidFile {getPidFile :: Path.Absolute}


-- | Take an exclusive lock on the PID file and record our PID in it. The lock
-- is held until the process exits. Throws if another process holds the lock,
-- meaning a daemon is already running.
claim :: (FileSystem :> es, Reader PidFile :> es) => Eff es (Either Text ())
claim = do
    _ :: StaticRep FileSystem <- getStaticRep
    PidFile pidFile <- Reader.ask
    unsafeEff_ do
        -- ReadWriteMode neither truncates nor fails if the file exists.
        -- Truncating before taking the lock would wipe the PID of a daemon
        -- that is still running.
        h <- IO.openFile (Path.toFilePath pidFile) IO.ReadWriteMode
        locked <- Lock.hTryLock h Lock.ExclusiveLock `onException` IO.hClose h
        if locked
            then do
                IO.hClose h
                pure
                    $ Left
                    $ toText
                    $ "PID file is locked by another process: " <> Path.toFilePath pidFile
            else do
                IO.hSetFileSize h 0
                pid <- Process.getCurrentPid
                IO.hPutStr h $ show pid
                IO.hFlush h
                -- The handle must outlive this function: closing it, or letting the
                -- GC finalise it, releases the lock. A stable pointer that is never
                -- freed keeps it reachable for the lifetime of the process.
                void $ StablePtr.newStablePtr h
                pure $ Right ()


-- | Check whether another process (or this one) currently holds the lock on a
-- 'PidFile'.
--
-- To remain OS-agnostic, this function attempts to take a lock, and releases
-- it immediately. If it fails to take a lock with a @ResourceBusy@, then we
-- assume the 'PidFile' is locked. If you have manually locked the 'PidFile'
-- with a shared lock instead of a mutual lock, this function will return
-- 'False'.
--
-- If the file does not exist, this function returns 'False'.
isLocked :: (FileSystem :> es) => PidFile -> Eff es Bool
isLocked (PidFile pidFile) = do
    exists <- File.exists pidFile
    if exists
        then unsafeEff_ probe
        else pure False
  where
    probe =
        withProbeHandle `catch` \e ->
            -- If this process already holds the file open for writing, GHC's
            -- own in-process locking rejects the open; that also means locked.
            if isAlreadyInUseError e then pure True else ioError e
    withProbeHandle =
        bracket (IO.openFile (Path.toFilePath pidFile) IO.ReadMode) IO.hClose \h -> do
            gotLock <- Lock.hTryLock h Lock.SharedLock
            when gotLock $ Lock.hUnlock h
            pure $ not gotLock


-- | Waits until a given 'PidFile' is unlocked, or until the passed @timeout@
-- number of microseconds have passed. Returns 'True' if the 'PidFile' was
-- unlocked before the timeout. Returns 'False' otherwise.
waitUntilUnlocked :: (Concurrent :> es, FileSystem :> es) => Int -> PidFile -> Eff es Bool
waitUntilUnlocked timeout pidFile = do
    locked <- isLocked pidFile
    if
        | locked && timeout <= 0 -> pure False
        | locked -> do
            threadDelay delay
            waitUntilUnlocked (timeout - delay) pidFile
        | otherwise -> pure True
  where
    delay = 100

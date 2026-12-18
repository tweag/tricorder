-- | Claiming the daemon's PID file.
--
-- The lock is what makes a PID file "live": the @daemons@ package's
-- @isRunning@ treats the daemon as running while some process holds a write
-- lock on the file, and reads the PID from its contents.
module Tricorder.Daemon.PidFileLock
    ( claim
    , isLocked
    )
where

import Effectful (IOE)
import Effectful.Dispatch.Static (unsafeEff_)
import Effectful.Exception (bracket)
import Effectful.FileSystem (FileSystem)
import Effectful.Reader.Static (Reader, ask)
import System.IO (SeekMode (..))
import System.Posix.Files (setFdSize, stdFileMode)
import System.Posix.IO
    ( LockRequest (..)
    , OpenFileFlags (..)
    , OpenMode (..)
    , closeFd
    , defaultFileFlags
    , fdWrite
    , getLock
    , openFd
    , setLock
    )
import System.Posix.IO.ByteString (fdRead)
import System.Posix.Process (getProcessID)

import Atelier.FileSystem.File qualified as File
import Atelier.FileSystem.Path qualified as Path
import Data.ByteString.Char8 qualified as B8

import Tricorder.Runtime.PidFile (PidFile (..))


-- | Take an exclusive lock on the PID file and record our PID in it. The lock
-- is held until the process exits. Throws if another process holds the lock,
-- meaning a daemon is already running.
claim :: (IOE :> es, Reader PidFile :> es) => Eff es ()
claim = do
    PidFile pidFile <- ask
    liftIO do
        -- No O_TRUNC: truncating before taking the lock would wipe the PID of
        -- a daemon that is still running.
        fd <-
            openFd
                (Path.toFilePath pidFile)
                ReadWrite
                defaultFileFlags {creat = Just stdFileMode, cloexec = True}
        setLock fd (WriteLock, AbsoluteSeek, 0, 0)
        setFdSize fd 0
        pid <- getProcessID
        -- The fd stays open on purpose: closing it would release the lock.
        void $ fdWrite fd (show pid)


-- | Inspect a 'PidFile' and check whether a process has a lock on it.
isLocked :: (FileSystem :> es) => PidFile -> Eff es Bool
isLocked (PidFile pidFile) = do
    dfe <- File.exists pidFile
    if dfe
        then do
            (pid, ml) <- bracket
                (unsafeEff_ $ openFd fp ReadWrite defaultFileFlags)
                (unsafeEff_ . closeFd)
                \fd -> do
                    -- Is there an *incompatible* lock on the pidfile?
                    ml <- unsafeEff_ $ getLock fd (WriteLock, AbsoluteSeek, 0, 0)
                    pid <- unsafeEff_ $ fdRead fd 100 >>= \x -> return (B8.unpack x)
                    pure (pid, ml)

            case ml of
                Nothing -> do
                    pid' <- unsafeEff_ getProcessID
                    return $ readMaybe pid == Just pid'
                Just _ ->
                    -- There is an incompatible lock, so we have to assume it
                    -- is locked by the desired process.
                    return True
        else do
            return False
  where
    fp = Path.toFilePath pidFile

-- |
-- Module      : Atelier.Daemons.KillProcess
-- Description : Function for killing a process on @windows@ systems.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
-- Portability : non-portable (requires windows)
module Atelier.Daemons.KillProcess (killProcess) where

import System.Process (Pid)

import System.Win32.Process qualified as Win


killProcess :: Pid -> IO ()
killProcess = Win.terminateProcessById

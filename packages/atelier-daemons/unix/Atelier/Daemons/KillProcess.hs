-- |
-- Module      : Atelier.Daemons.KillProcess
-- Description : Function for killing a process on @unix@ systems.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
-- Portability : non-portable (requires unix)
module Atelier.Daemons.KillProcess (killProcess) where

import System.Process (Pid)

import System.Posix.Signals qualified as Posix


killProcess :: Pid -> IO ()
killProcess = Posix.signalProcess Posix.sigKILL

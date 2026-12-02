module Atelier.Effects.Daemons.PidFile (PidFile (..)) where

import Atelier.FileSystem.Path qualified as Path


-- | The path to a daemon's PID file, used to track and control it.
newtype PidFile = PidFile {getPidFile :: Path.Absolute}

module Tricorder.CLI.App.Daemon (run) where

import Atelier.Effects.Console (Console)
import Atelier.Effects.Daemons.Process (Daemons)
import Atelier.Effects.Delay (Delay)
import Atelier.Effects.Env (Env)
import Atelier.Effects.Handles (Handles)
import Atelier.Effects.Input (Input, input)
import Atelier.Effects.Timeout (Timeout)
import Effectful.FileSystem (FileSystem)
import Effectful.Reader.Static (Reader)
import Tricorder.API.Daemon.Command (Command (..))
import Prelude hiding (force)

import Atelier.Effects.Console qualified as Console
import Data.Text qualified as T

import Tricorder.CLI.Daemon (restartDaemon, startDaemon, stopDaemon, waitForDaemon)
import Tricorder.CLI.Operations (showDaemonInfo)
import Tricorder.Daemon.DaemonInfo (DaemonInfo)
import Tricorder.Runtime.LogPath (LogPath)
import Tricorder.Runtime.PidFile (PidFile)
import Tricorder.Runtime.SocketPath (SocketPath)
import Tricorder.Socket.Client (isDaemonRunning)
import Tricorder.Socket.UnixSocket (UnixSocket)


run
    :: ( Console :> es
       , Daemons :> es
       , Delay :> es
       , Env :> es
       , FileSystem :> es
       , Handles :> es
       , Input DaemonInfo :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , Timeout :> es
       , UnixSocket :> es
       )
    => Command -> Eff es ()
run = \case
    Start -> do
        running <- isDaemonRunning
        if running
            then
                Console.putStrLn "Daemon already running."
            else do
                startDaemon
                ready <- waitForDaemon
                if ready
                    then
                        Console.putStrLn "Daemon started."
                    else
                        Console.putStrLn "Daemon started, but the socket is not responding yet."
    Stop force -> do
        running <- isDaemonRunning
        when running
            $ stopDaemon force >>= \case
                Left reasons ->
                    Console.putTextLn
                        $ T.intercalate "\n"
                        $ "Was unable to stop the daemon:" : reasons
                Right result -> do
                    Console.putTextLn result
    Restart force ->
        restartDaemon force >>= \case
            Just (Left reasons) -> traverse_ Console.putTextLn reasons
            _ -> pass
    Info format -> do
        daemonInfo <- input
        showDaemonInfo format daemonInfo
    Run ->
        -- Should be handled in Tricorder.CLI.Main
        pure ()

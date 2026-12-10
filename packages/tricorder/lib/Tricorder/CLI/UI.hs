module Tricorder.CLI.UI
    ( viewUi
    )
where

import Atelier.Effects.Clock (Clock)
import Atelier.Effects.Conc (Conc)
import Atelier.Effects.Console (Console)
import Atelier.Effects.Delay (Delay)
import Atelier.Effects.Exit (Exit)
import Atelier.Effects.Handles (Handles)
import Atelier.Process.Typed (TypedProcess)
import Brick (App (..), EventM, neverShowCursor)
import Brick.BChan (BChan, writeBChanNonBlocking)
import Brick.Keybindings (KeyConfig, KeyDispatcher)
import Effectful.Concurrent (Concurrent)
import Effectful.Concurrent.STM (TVar, atomically, newTVarIO, readTVarIO, writeTVar)
import Effectful.Environment (Environment)
import Effectful.Exception (bracket_, trySync)
import Effectful.Reader.Static (Reader, ask)

import Atelier.Effects.Conc qualified as Conc
import Atelier.Process.Typed qualified as Process.Typed
import Effectful.Environment qualified as Environment
import Tricorder.API.Command qualified as Command
import Tricorder.API.Daemon.Command qualified as Daemon.Command
import Tricorder.API.IfThereArePendingQueries qualified as IfThereArePendingQueries

import Tricorder.CLI.Daemon (waitForDaemon)
import Tricorder.CLI.UI.Brick (Brick)
import Tricorder.CLI.UI.BrickChan (BrickChan)
import Tricorder.CLI.UI.Event (Event (..), handleEvent)
import Tricorder.CLI.UI.Keys (KeyEvent, mkDispatcher)
import Tricorder.CLI.UI.State (State (..), Viewports (..))
import Tricorder.CLI.UI.View (mkAttrMap, view)
import Tricorder.Runtime.SocketPath (SocketPath (..))
import Tricorder.Socket.Client (queryWatch)
import Tricorder.Socket.UnixSocket (UnixSocket)

import Tricorder.CLI.UI.Brick qualified as Brick
import Tricorder.CLI.UI.BrickChan qualified as BrickChan
import Tricorder.CLI.UI.Keys qualified as Keys
import Tricorder.CLI.UI.State qualified as Model


-- | Connect to the daemon and render a live-updating build status display using
-- a brick TUI. Quits on @q@ or @Esc@; arrow keys scroll the viewport; @R@
-- restarts the daemon.
viewUi
    :: ( Brick :> es
       , BrickChan :> es
       , Clock :> es
       , Conc :> es
       , Concurrent :> es
       , Console :> es
       , Delay :> es
       , Environment :> es
       , Exit :> es
       , Handles :> es
       , Reader Keys.Config :> es
       , Reader SocketPath :> es
       , TypedProcess :> es
       , UnixSocket :> es
       )
    => Eff es ()
viewUi = do
    SocketPath sockPath <- ask
    chan <- BrickChan.newBChan 10
    restartChan <- BrickChan.newBChan 1
    -- Set while a restart we triggered is in flight, so the watch loop stays
    -- patient and reconnects to the fresh daemon instead of giving up.
    restarting <- newTVarIO False
    initialState <- Model.init
    Conc.scoped do
        _ <-
            Conc.fork do
                queryWatch sockPath (readTVarIO restarting)
                    $ BrickChan.writeBChan chan . NewBuildState
                BrickChan.writeBChan chan $ FailedBuild "Lost contact with the daemon"
        _ <- Conc.fork $ restartWorker restartChan restarting
        keyConfig <- Keys.mkKeyConfig
        let requestRestart = void $ writeBChanNonBlocking restartChan ()
        dispatcher <- mkDispatcher requestRestart keyConfig
        void
            $ Brick.runBrickApp
                chan
                (watchApp keyConfig dispatcher)
                initialState


-- | Wait for restart requests from the TUI and service each one by spawning a
-- fresh @tricorder restart@ process.
--
-- The restart must happen out-of-process: starting the daemon double-forks (see
-- "System.Posix.Daemon"), and forking this vty-controlled process knocks the
-- terminal out of the raw mode brick set up, so keystrokes stop being captured.
-- Delegating to a separate process keeps the fork isolated. The brick event
-- handler signals us over @restartChan@ because it cannot run these effects.
restartWorker
    :: ( BrickChan :> es
       , Concurrent :> es
       , Delay :> es
       , Environment :> es
       , Reader SocketPath :> es
       , TypedProcess :> es
       , UnixSocket :> es
       )
    => BChan ()
    -> TVar Bool
    -> Eff es ()
restartWorker restartChan restarting = forever
    $ bracket_
        (BrickChan.readBChan restartChan >> atomically (writeTVar restarting True))
        (atomically $ writeTVar restarting False)
        do
            self <- Environment.getExecutablePath
            -- Swallow failures: a restart that errors must not take down the TUI, and
            -- the flag has to be cleared either way.
            _ <-
                trySync
                    $ Process.Typed.runProcess
                    $ Process.Typed.proc self
                    $ Command.toArgs
                    $ Command.Daemon
                    $ Daemon.Command.Restart IfThereArePendingQueries.DontWait
            void waitForDaemon


watchApp
    :: KeyConfig KeyEvent
    -> KeyDispatcher KeyEvent (EventM Viewports State)
    -> App State Event Viewports
watchApp keyConfig dispatcher =
    App
        { appDraw = view keyConfig dispatcher
        , appChooseCursor = neverShowCursor
        , appHandleEvent = handleEvent dispatcher
        , appStartEvent = pure ()
        , appAttrMap = mkAttrMap
        }

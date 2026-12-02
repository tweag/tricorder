module Tricorder.Daemon.Main (main, mainIO) where

import Atelier.Signal (installTerminationHandler)
import Data.Default (def)
import Effectful (IOE, runEff)
import Effectful.Concurrent (runConcurrent)
import System.IO (stderr)

import Atelier.Effects.Arguments qualified as Arguments
import Atelier.Effects.Chan qualified as Chan
import Atelier.Effects.Clock qualified as Clock
import Atelier.Effects.Conc qualified as Conc
import Atelier.Effects.Console qualified as Console
import Atelier.Effects.Debounce qualified as Debounce
import Atelier.Effects.Delay qualified as Delay
import Atelier.Effects.Env qualified as Env
import Atelier.Effects.Exit qualified as Exit
import Atelier.Effects.FSNotify qualified as FSNotify
import Atelier.Effects.FileSystem.Glob qualified as Glob
import Atelier.Effects.FileWatcher qualified as FileWatcher
import Atelier.Effects.Handles qualified as Handles
import Atelier.Effects.Input qualified as Input
import Atelier.Effects.Log qualified as Log
import Atelier.Effects.PubSub qualified as PubSub
import Atelier.Effects.PubSub.Pub qualified as Pub
import Atelier.Effects.PubSub.Sub qualified as Sub
import Atelier.Effects.Timeout qualified as Timeout
import Effectful.Environment qualified as Environment
import Effectful.FileSystem qualified as FileSystem
import Effectful.Process qualified as Process
import Effectful.Reader.Static qualified as Reader
import Effectful.State.Static.Shared qualified as State

import Tricorder.Build.Changes (ProjectChangeDetected, SourceChangeDetected)
import Tricorder.Config (asInput)
import Tricorder.Daemon.Watch (WatchedFile)
import Tricorder.Session.CabalFile (inputCabalFiles)
import Tricorder.SourceLookup.GhcPkg (runGhcPkgIO)

import Tricorder.Build.Id qualified as Build (Id (..))
import Tricorder.Build.Phase qualified as Build (Phase)
import Tricorder.Build.Phase qualified as Build.Phase
import Tricorder.Config.LoadedConfig qualified as LoadedConfig
import Tricorder.Daemon.Arguments qualified as Daemon.Arguments
import Tricorder.Daemon.Core qualified as Core
import Tricorder.Daemon.EvalCommentRunner qualified as EvalCommentRunner
import Tricorder.Daemon.Ghci.Session qualified as Ghci.Session
import Tricorder.Daemon.HookDispatch qualified as HookDispatch
import Tricorder.Daemon.Hpack qualified as Hpack
import Tricorder.Daemon.Hpack.Effect qualified as Hpack
import Tricorder.Daemon.IdleTimer qualified as IdleTimer
import Tricorder.Daemon.PidFileLock qualified as PidFileLock
import Tricorder.Daemon.TestRunner qualified as TestRunner
import Tricorder.Daemon.Watch qualified as Watch
import Tricorder.Logging.Severity.Config qualified as Log.Severity.Config
import Tricorder.Runtime.Cache qualified as Runtime.Cache
import Tricorder.Runtime.Directory qualified as Runtime.Directory
import Tricorder.Runtime.PidFile qualified as Runtime.PidFile
import Tricorder.Runtime.ProjectHash qualified as Runtime.ProjectHash
import Tricorder.Runtime.ProjectRoot qualified as Runtime.ProjectRoot
import Tricorder.Runtime.SocketPath qualified as Runtime.SocketPath
import Tricorder.Session qualified as Session
import Tricorder.Session.StackProject qualified as StackProject
import Tricorder.Session.State qualified as Session.State
import Tricorder.Session.State.Invalid qualified as Session.State.Result.Invalid
import Tricorder.Session.State.Result qualified as Session.State.Result
import Tricorder.Socket.Server qualified as Server
import Tricorder.Socket.UnixSocket qualified as UnixSocket
import Tricorder.Version qualified as Version
import Tricorder.Waiters qualified as Waiters


-- | Entry point for the standalone @tricorder-daemon@ executable, which parses
-- its own (minimal) command line. @tricorder daemon run@ calls 'main' directly.
mainIO :: IO ()
mainIO = runEff . Arguments.runIO . Daemon.Arguments.run $ main


main :: (IOE :> es) => Eff es ()
main =
    runConcurrent
        . FileSystem.runFileSystem
        . Process.runProcess
        . Environment.runEnvironment
        . Conc.runIO
        . Clock.runIO
        . Delay.runIO
        . Timeout.run
        . Debounce.run @FilePath
        . FSNotify.run
        . Glob.runIO
        . Env.runIO
        . Exit.runIO
        . Runtime.ProjectRoot.asReader
        . Runtime.ProjectHash.asReader
        . Runtime.Cache.asReader
        . LoadedConfig.asInput
        . Console.runHandle stderr
        . Log.Severity.Config.asInput
        . Log.runIO
        . FileWatcher.runIO
        . Runtime.Directory.asReader
        . Runtime.PidFile.asReader
        . Runtime.SocketPath.asReader
        . Chan.run
        . StackProject.inputWithCache
        . inputCabalFiles
        . runGhcPkgIO
        . Handles.run
        . UnixSocket.runIO
        . Ghci.Session.run
        . State.evalState (Build.Id 1)
        . Input.fromState @Build.Id
        . Hpack.run
        . EvalCommentRunner.run
        . TestRunner.run
        . Waiters.run
        . PubSub.run @Build.Phase
        . PubSub.run @ProjectChangeDetected
        . PubSub.run @SourceChangeDetected
        . PubSub.run @WatchedFile
        . Tricorder.Config.asInput
        . Session.State.eval
        . Input.withEff
            ( maybe def Session.idleTimeout
                . Session.State.Result.toMaybe
                <$> Session.State.currentSession
            )
        . IdleTimer.quitOnTimeout
        $ do
            -- Claim before anything else, so a second daemon exits early.
            PidFileLock.claim
            installTerminationHandler
            Log.info $ "Starting tricorder " <> Version.gitHash
            Conc.fork_ $ Sub.listen_ Watch.publishChange
            Conc.fork_ Server.main

            vacuous $ Session.State.withSession \sessionResult -> do
                case sessionResult of
                    Session.State.Result.Invalid invalid -> do
                        let msg =
                                "Unable to start builder due to invalid session: "
                                    <> Session.State.Result.Invalid.reason invalid
                        Log.err msg
                        Pub.publish $ Build.Phase.Failed msg
                    Session.State.Result.Ok session -> do
                        void $ Conc.fork $ Hpack.main session
                        Conc.fork_ $ HookDispatch.main session

                        root <- Reader.ask
                        Conc.fork_ $ Watch.files root session
                        vacuous $ Core.main session

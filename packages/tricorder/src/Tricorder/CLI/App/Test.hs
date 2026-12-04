module Tricorder.CLI.App.Test (run) where

import Atelier.Effects.Console (Console)
import Atelier.Effects.Daemons.Forking (Daemons)
import Atelier.Effects.Delay (Delay)
import Atelier.Effects.Env (Env)
import Atelier.Effects.Exit (Exit)
import Atelier.Effects.Handles (Handles)
import Effectful (IOE)
import Effectful.FileSystem (FileSystem)
import Effectful.Reader.Static (Reader)
import Tricorder.API.IfBuildIsPending (IfBuildIsPending (..))
import Tricorder.API.IfDaemonIsStopped (IfDaemonIsStopped)
import Tricorder.API.OutputFormat (OutputFormat (..))
import Tricorder.API.Test (Command (..), SuitesOptions (..))

import Atelier.Effects.Console qualified as Console
import Atelier.Effects.Exit qualified as Exit
import Effectful.Reader.Static qualified as Reader
import Tricorder.API.FieldMask.Schema qualified as FieldMask.Schema
import Tricorder.API.IfBuildIsPending qualified as IfBuildIsPending
import Tricorder.API.IfDaemonIsStopped qualified as IfDaemonIsStopped
import Tricorder.API.Test.SuiteView.Schema qualified as SuiteView.Schema

import Tricorder.Runtime.LogPath (LogPath)
import Tricorder.Runtime.PidFile (PidFile)
import Tricorder.Runtime.SocketPath (SocketPath (..))
import Tricorder.Socket.Client (queryStatus, queryStatusWait)
import Tricorder.Socket.UnixSocket (UnixSocket)

import Tricorder.Build.State qualified as Build (State)
import Tricorder.CLI.App.Test.Json qualified as Json
import Tricorder.CLI.App.Test.Text qualified as Text
import Tricorder.CLI.Daemon qualified as Daemons
import Tricorder.Session.TestTarget qualified as TestTarget
import Tricorder.Socket.Client qualified as Client


run
    :: ( Console :> es
       , Daemons :> es
       , Delay :> es
       , Env :> es
       , Exit :> es
       , FileSystem :> es
       , Handles :> es
       , IOE :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => Command -> Eff es ()
run command =
    printResult =<< case command of
        Suites opts -> showSuites opts


printResult :: (Console :> es, Exit :> es) => Either Text Text -> Eff es ()
printResult = \case
    Left err -> do
        Console.putTextLn err
        Exit.failure
    Right res ->
        Console.putTextLn res


showSuites
    :: ( Daemons :> es
       , Delay :> es
       , Env :> es
       , FileSystem :> es
       , Handles :> es
       , IOE :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => SuitesOptions -> Eff es (Either Text Text)
showSuites opts =
    case validated of
        Left err -> pure $ case opts.format of
            TextOutput -> Left $ "Error: " <> err
            JsonOutput -> Json.argumentError err
        Right (targets, selection) ->
            ensureDaemonRunning opts.ifDaemonIsStopped do
                result <- awaitBuildStatus opts.ifBuildIsPending
                case opts.format of
                    TextOutput ->
                        pure
                            $ Text.wrapTextShow result
                            $ Text.showBasePhase
                            $ Text.showSuites targets opts.testFilter selection
                    JsonOutput ->
                        pure
                            $ Json.wrapSuites selection
                            $ Json.showBasePhase result
                            $ Json.showSuites targets opts.testFilter selection
  where
    validated = do
        targets <- traverse parseTarget opts.suiteNames
        selection <-
            FieldMask.Schema.select SuiteView.Schema.schema
                $ fromMaybe SuiteView.Schema.defaultFields opts.fields
        pure (targets, selection)
    parseTarget suiteName =
        maybeToRight
            ( "invalid test suite name: "
                <> suiteName
                <> ". Test suite names are expected to be in the format of a Cabal target."
            )
            $ TestTarget.parse suiteName


awaitBuildStatus
    :: ( Handles :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => IfBuildIsPending -> Eff es (Either Text Build.State)
awaitBuildStatus wait = do
    SocketPath sockPath <- Reader.ask
    case wait of
        IfBuildIsPending.WaitForBuild -> queryStatusWait sockPath
        IfBuildIsPending.UseCurrent -> queryStatus sockPath


ensureDaemonRunning
    :: ( Daemons :> es
       , Delay :> es
       , Env :> es
       , FileSystem :> es
       , IOE :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => IfDaemonIsStopped -> Eff es (Either Text Text) -> Eff es (Either Text Text)
ensureDaemonRunning ifDaemonIsStopped continue = do
    isRunning <- Client.isDaemonRunning
    case (ifDaemonIsStopped, isRunning) of
        (IfDaemonIsStopped.DoNothing, False) -> pure $ Left "daemon is stopped"
        (IfDaemonIsStopped.StartDaemon, False) -> do
            ensureDaemonIsRunning
            continue
        (_, True) -> continue


ensureDaemonIsRunning
    :: ( Daemons :> es
       , Delay :> es
       , Env :> es
       , FileSystem :> es
       , IOE :> es
       , Reader LogPath :> es
       , Reader PidFile :> es
       , Reader SocketPath :> es
       , UnixSocket :> es
       )
    => Eff es ()
ensureDaemonIsRunning = do
    Daemons.startDaemon
    void Daemons.waitForDaemon

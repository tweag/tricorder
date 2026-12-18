module Tricorder.Daemon.Hpack.Effect
    ( Hpack (..)
    , Result (..)
    , hpackIsInPath
    , hpack
    , run
    )
where

import Effectful (Effect)
import Effectful.Dispatch.Dynamic (interpret_)
import Effectful.Exception (trySync)
import Effectful.Process (Process)
import Effectful.TH (makeEffect)
import System.Exit (ExitCode (..))

import Atelier.FileSystem.Path qualified as Path
import Atelier.Process.Typed qualified as Process.Typed
import Data.ByteString.Char8 qualified as B8


data Hpack :: Effect where
    HpackIsInPath :: Hpack m Bool
    Hpack :: Path.Absolute -> Hpack m (Either Text Result)


data Result
    = Generated
    | Unchanged
    | WasGeneratedWithNewerHpack
    | WasEditedManually
    | UnknownSuccess Text


makeEffect ''Hpack


run :: (Process :> es) => Eff (Hpack : es) a -> Eff es a
run = interpret_ \case
    HpackIsInPath -> do
        exitCode <- Process.Typed.runProcess $ Process.Typed.shell "command -v hpack"
        pure $ exitCode == ExitSuccess
    Hpack path -> do
        res <-
            trySync
                $ Process.Typed.readProcess
                $ Process.Typed.setWorkingDir (Path.toFilePath $ Path.takeDirectory path)
                $ Process.Typed.shell "hpack"
        case res of
            Left ex -> pure $ Left $ show ex
            Right (exitCode, lstdout, lstderr) -> do
                let stdout = toStrict lstdout
                    stderr = toStrict lstderr
                    infoMsg =
                        if
                            | "generated" `B8.isInfixOf` stdout -> Generated
                            | "is up-to-date" `B8.isInfixOf` stdout -> Unchanged
                            | "generated with a newer version" `B8.isInfixOf` stdout -> WasGeneratedWithNewerHpack
                            | "was modified manually" `B8.isInfixOf` stdout -> WasEditedManually
                            | otherwise -> UnknownSuccess $ decodeUtf8 stdout
                if exitCode == ExitSuccess
                    then
                        pure $ Right $ infoMsg
                    else
                        pure $ Left $ decodeUtf8 stderr

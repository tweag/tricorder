module Tricorder.Session.Stage.Build.Session
    ( Session (..)
    , resolve
    , display
    )
where

import Atelier.Types.JSON.Cased (Cased (..), Casing (..))
import Data.Aeson (ToJSON)
import Data.Default (Default (..))
import Effectful.FileSystem (FileSystem)
import Effectful.Reader.Static (Reader)

import Data.Text qualified as T
import Effectful.Reader.Static qualified as Reader

import Tricorder.Runtime.ProjectRoot (ProjectRoot)
import Tricorder.Session.CabalFile (CabalFile)
import Tricorder.Session.CommandConfig (CommandConfig (..))
import Tricorder.Session.CommandTemplate (CommandTemplate)
import Tricorder.Session.Config (Config (..))
import Tricorder.Session.Repl (Repl)
import Tricorder.Session.Target (Target)
import Tricorder.Session.Util (displayList, indent)

import Tricorder.Daemon.Ghci.Config qualified as Ghci (Config)
import Tricorder.Daemon.Ghci.Config qualified as Ghci.Config
import Tricorder.Daemon.Ghci.Config.File qualified as Ghci.Config.File
import Tricorder.Session.CommandTemplate qualified as CommandTemplate
import Tricorder.Session.Stage qualified as Stage
import Tricorder.Session.Stage.Build.Command qualified as BuildCommand
import Tricorder.Session.Target qualified as Target


data Session = Session
    { commandTemplate :: CommandTemplate 'Stage.Build
    , targets :: [Target]
    , ghci :: Ghci.Config
    }
    deriving stock (Eq, Generic)
    deriving (ToJSON) via Cased QuietSnake Session


instance Default Session where
    def = Session def [] def


resolve
    :: (FileSystem :> es, Reader ProjectRoot :> es)
    => Config -> Repl -> Set CabalFile -> Eff es Session
resolve config repl projectFiles = do
    projectRoot <- Reader.ask
    (commandTemplate, targets) <- BuildCommand.resolve projectRoot config repl effectiveTargets
    pure
        $ Session
            { commandTemplate
            , targets
            , ghci = maybe def Ghci.Config.File.toConfig config.build.ghci
            }
  where
    rawBuildTargets = fromMaybe [] config.build.targets
    effectiveTargets = Target.resolve projectFiles rawBuildTargets


display :: Session -> Text
display cfg =
    T.intercalate
        "\n"
        [ "Command template:"
        , indent $ CommandTemplate.display cfg.commandTemplate
        , "Targets:"
        , indent $ displayList Target.render cfg.targets
        , "GHCi config:"
        , indent $ Ghci.Config.display cfg.ghci
        ]

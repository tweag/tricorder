-- |
-- Module      : Atelier.Glob
-- Description : Lifted Glob functions for use with effectful and atelier-path.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
module Atelier.Glob
    ( -- * Effect
      Glob
    , run

      -- * Data type
    , Glob.Pattern

      -- * Functions

      -- ** Compilation
    , Glob.compile
    , Glob.decompile
    , Glob.simplify

      -- *** Options
    , Glob.CompOptions (..)
    , Glob.compileWith
    , Glob.tryCompileWith

      -- **** Predefined option sets
    , Glob.compDefault
    , Glob.compPosix

      -- ** Matching
    , Glob.match
    , globDir
    , globDir1
    , glob

      -- *** Options
    , Glob.MatchOptions (..)
    , Glob.matchWith
    , Glob.GlobOptions (..)
    , globDirWith

      -- **** Predefined option sets
    , Glob.matchDefault
    , Glob.matchPosix
    , Glob.globDefault

      -- ** Miscellaneous
    , Glob.commonDirectory
    , Glob.isLiteral
    )
where

import Effectful (Dispatch (..), DispatchOf, Effect, IOE)
import Effectful.Dispatch.Static
    ( SideEffects (..)
    , StaticRep
    , evalStaticRep
    , getStaticRep
    , unsafeEff_
    )
import System.FilePath.Glob (GlobOptions, Pattern)

import Atelier.FileSystem.Path qualified as Path
import System.FilePath.Glob qualified as Glob


data Glob :: Effect


type instance DispatchOf Glob = 'Static 'WithSideEffects


data instance StaticRep Glob = Glob


-- | Lifted 'Glob.globDir'.
globDir :: (Glob :> es) => [Pattern] -> Path.Absolute -> Eff es [[Path.Absolute]]
globDir patterns filePath = do
    Glob <- getStaticRep
    -- Should be safe to use `rights` here, unless `glob` does not behave
    -- the way they describe. The only instance this is unsafe is if you
    -- pass a `Path.relative @""`, an empty relative path, which causes
    -- `glob` to use the current working directory as the prefix for the
    -- resulting matches, which makes them in actuality _absolute_ paths.
    -- Because of this gotcha, we restrict ourselves to 'Path.Absolute'
    -- here.
    fmap (fmap (rights . fmap Path.fromFilePath))
        $ unsafeEff_
        $ Glob.globDir patterns
        $ Path.toFilePath filePath


-- | Lifted 'Glob.globDir1'.
globDir1 :: (Glob :> es) => Pattern -> Path.Absolute -> Eff es [Path.Absolute]
globDir1 pattern filePath = do
    Glob <- getStaticRep
    fmap (rights . fmap Path.fromFilePath)
        $ unsafeEff_
        $ Glob.globDir1 pattern
        $ Path.toFilePath filePath


-- | Lifted 'Glob.glob'.
glob :: (Glob :> es) => String -> Eff es [Path.Absolute]
glob pattern = do
    Glob <- getStaticRep
    fmap (rights . fmap Path.fromFilePath) $ unsafeEff_ $ Glob.glob pattern


-- | Lifted 'Glob.globDirWith'.
globDirWith
    :: (Glob :> es)
    => GlobOptions
    -> [Pattern]
    -> Path.Absolute
    -> Eff es ([[Path.Absolute]], Maybe [Path.Absolute])
globDirWith opts patterns filePath = do
    Glob <- getStaticRep
    fmap
        ( bimap
            (fmap (rights . fmap Path.fromFilePath))
            (fmap (rights . fmap Path.fromFilePath))
        )
        $ unsafeEff_
        $ Glob.globDirWith opts patterns
        $ Path.toFilePath filePath


run :: (IOE :> es) => Eff (Glob : es) a -> Eff es a
run = evalStaticRep Glob

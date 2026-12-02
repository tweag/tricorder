{-# LANGUAGE AllowAmbiguousTypes #-}
{-# LANGUAGE UndecidableInstances #-}

-- | Derive 'FromJSON' and 'ToJSON' for a type so its Haskell field names and
-- constructor tags map to JSON in a chosen casing convention.
--
-- The casing is selected at the type level with a promoted 'Casing'
-- constructor. Derive via this wrapper to keep idiomatic Haskell names while
-- exposing whichever convention the wire format requires:
--
-- @
-- data Settings = Settings { maxRetries :: Int, dryRun :: Bool }
--     deriving stock (Generic)
--     deriving (FromJSON, ToJSON) via (Cased 'Kebab Settings)
-- @
--
-- This encodes @Settings 3 True@ as @{\"max-retries\": 3, \"dry-run\": true}@.
module Atelier.Types.JSON.Cased
    ( Cased (..)
    , Casing (..)
    , KnownCasing (..)
    , casedOptions
    , casingOptions
    , applyCasing
    )
where

import Data.Aeson
    ( FromJSON (..)
    , GFromJSON
    , GToJSON
    , Options (..)
    , ToJSON (..)
    , Zero
    , defaultOptions
    , genericParseJSON
    , genericToJSON
    )
import Data.Default (Default (..))
import GHC.Generics (Rep)

import Text.Casing qualified as Casing


-- | Casing conventions for JSON field names and constructor tags.
data Casing
    = -- | @camelCase@
      Camel
    | -- | @PascalCase@
      Pascal
    | -- | @quiet_snake_case@
      QuietSnake
    | -- | @SCREAMING_SNAKE_CASE@
      ScreamingSnake
    | -- | @kebab-case@
      Kebab
    deriving stock (Bounded, Enum, Eq, Show)


-- | Carrier for deriving JSON instances generically in the casing @c@.
newtype Cased (c :: Casing) a = Cased {getCased :: a}


instance (Default a) => Default (Cased c a) where
    def = Cased def


instance (GFromJSON Zero (Rep a), Generic a, KnownCasing c) => FromJSON (Cased c a) where
    parseJSON = fmap Cased . genericParseJSON (casedOptions @c)


instance (GToJSON Zero (Rep a), Generic a, KnownCasing c) => ToJSON (Cased c a) where
    toJSON = genericToJSON (casedOptions @c) . getCased


-- | Reflect a type-level 'Casing' to its term-level value.
class KnownCasing (c :: Casing) where
    casingVal :: Casing


instance KnownCasing 'Camel where casingVal = Camel


instance KnownCasing 'Pascal where casingVal = Pascal


instance KnownCasing 'QuietSnake where casingVal = QuietSnake


instance KnownCasing 'ScreamingSnake where casingVal = ScreamingSnake


instance KnownCasing 'Kebab where casingVal = Kebab


-- | Aeson 'Options' for the type-level casing @c@.
casedOptions :: forall c. (KnownCasing c) => Options
casedOptions = casingOptions (casingVal @c)


-- | Aeson 'Options' that apply the given casing to both field labels and
-- constructor tags.
casingOptions :: Casing -> Options
casingOptions casing =
    defaultOptions
        { constructorTagModifier = applyCasing casing
        , fieldLabelModifier = applyCasing casing
        }


-- | Convert a Haskell identifier (camelCase or PascalCase) to the given casing.
applyCasing :: Casing -> String -> String
applyCasing = \case
    Camel -> Casing.camel
    Pascal -> Casing.pascal
    QuietSnake -> Casing.quietSnake
    ScreamingSnake -> Casing.screamingSnake
    Kebab -> Casing.kebab

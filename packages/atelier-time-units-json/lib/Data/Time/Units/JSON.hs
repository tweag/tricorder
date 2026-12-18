{-# LANGUAGE DerivingStrategies #-}

-- | Newtypes for deriving 'FromJSON' and 'ToJSON' instances from @aeson@ for
-- 'TimeUnit' types from the @time-units@ package.
--
-- @
-- import Data.Aeson qualified as Aeson
-- import Data.Time.Units qualified as Units
-- import Data.Time.Units.JSON qualified as JSON
--
-- data Rec = Rec
--     { startDelay :: StartDelay
--     }
-- newtype StartDelay = StartDelay Units.Second
--     deriving (Aeson.FromJSON, Aeson.ToJSON) via JSON.AsRawUnit Units.Second
--
-- test1 = Aeson.decode @(JSON.AsRawUnit Units.Second) "123" == Just (123 :: Units.Second)
-- test2 = Aeson.decode @(JSON.AsMicroseconds Units.Second) "123000000" == Just (123 :: Units.Second)
-- @
module Data.Time.Units.JSON
    ( AsMicroseconds (..)
    , AsRawUnit (..)
    )
where

import Data.Aeson (FromJSON (..), ToJSON (..))
import Data.Time.Units (TimeUnit (..))
import GHC.Generics (Generic)


newtype AsMicroseconds unit = AsMicroseconds {getAsMicroseconds :: unit}
    deriving stock (Eq, Functor, Generic, Show)


instance (TimeUnit unit) => ToJSON (AsMicroseconds unit) where
    toJSON = toJSON . toMicroseconds . getAsMicroseconds


instance (TimeUnit unit) => FromJSON (AsMicroseconds unit) where
    parseJSON = fmap (AsMicroseconds . fromMicroseconds) . parseJSON


newtype AsRawUnit unit = AsRawUnit {getAsRawUnit :: unit}
    deriving stock (Eq, Functor, Generic, Show)


instance (Integral unit) => ToJSON (AsRawUnit unit) where
    toJSON = toJSON . toInteger . getAsRawUnit


instance (Integral unit) => FromJSON (AsRawUnit unit) where
    parseJSON = fmap (AsRawUnit . fromInteger) . parseJSON

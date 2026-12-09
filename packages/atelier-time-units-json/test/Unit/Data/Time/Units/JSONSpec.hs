{-# LANGUAGE OverloadedStrings #-}

module Unit.Data.Time.Units.JSONSpec
    ( unit_AsRawUnit_roundtrip
    , unit_AsRawUnit_outputs_raw_unit
    , unit_AsMicroseconds_roundtrip
    , unit_AsMicroseconds_outputs_microseconds
    )
where

import Data.Aeson (decode, encode)
import Data.Time.Units (Second)
import Test.Tasty.HUnit (Assertion, (@?=))

import Data.Time.Units.JSON (AsMicroseconds (..), AsRawUnit (..))


unit_AsRawUnit_roundtrip :: Assertion
unit_AsRawUnit_roundtrip =
    decode (encode (AsRawUnit (123 :: Second))) @?= Just (AsRawUnit (123 :: Second))


unit_AsRawUnit_outputs_raw_unit :: Assertion
unit_AsRawUnit_outputs_raw_unit =
    encode (AsRawUnit (123 :: Second)) @?= "123"


unit_AsMicroseconds_roundtrip :: Assertion
unit_AsMicroseconds_roundtrip =
    decode (encode (AsMicroseconds (123 :: Second))) @?= Just (AsMicroseconds (123 :: Second))


unit_AsMicroseconds_outputs_microseconds :: Assertion
unit_AsMicroseconds_outputs_microseconds =
    encode (AsMicroseconds (123 :: Second)) @?= "123000000"

{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE LambdaCase #-}
{-# LANGUAGE TemplateHaskell #-}
{-# LANGUAGE TypeFamilies #-}

-- |
-- Module      : Atelier.Clock
-- Description : Simple, mockable Clock effect for effectful programs.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
-- Portability : non-portable (requires POSIX)
--
-- A clock effect for reading the current time and time zone.
--
-- Putting wall-clock reads behind an effect keeps time-dependent code
-- testable: 'run' uses the system clock, while 'fromConst', 'fromState' and
-- 'fromList' supply deterministic times for tests.
--
-- > import Atelier.Clock qualified as Clock
-- > import Effectful (runEff)
--
-- > main :: IO ()
-- > main = runEff . Clock.run $ do
-- >     now <- Clock.now
-- >     putStrLn $ "Current time is " <> show now
module Atelier.Clock
    ( Clock
    , UTCTime
    , TimeZone
    , now
    , timeZone
    , run
    , fromConst
    , fromState
    , fromList
    )
where

import Data.Time (UTCTime, getCurrentTime)
import Data.Time.LocalTime (TimeZone, getCurrentTimeZone, utc)
import Effectful (Eff, Effect, IOE, liftIO, (:>))
import Effectful.Dispatch.Dynamic (interpret_, reinterpret_)
import Effectful.State.Static.Shared (State)
import Effectful.TH (makeEffect)

import Effectful.Error.Static qualified as Error
import Effectful.State.Static.Shared qualified as State


-- | Effect for reading the current time and time zone.
data Clock :: Effect where
    -- | The current wall-clock time.
    Now :: Clock m UTCTime
    -- | The system's current time zone.
    TimeZone :: Clock m TimeZone


makeEffect ''Clock


-- | Interpret 'Clock' against the real system clock.
run :: (IOE :> es) => Eff (Clock : es) a -> Eff es a
run = interpret_ $ \case
    Now -> liftIO getCurrentTime
    TimeZone -> liftIO getCurrentTimeZone


-- | Interpret 'Clock' so 'now' always returns a fixed time. The time
-- zone is reported as 'utc'.
fromConst :: UTCTime -> Eff (Clock : es) a -> Eff es a
fromConst time = interpret_ $ \case
    Now -> pure time
    TimeZone -> pure utc


-- | Interpret 'Clock' so 'now' reads from a mutable 'State' cell,
-- letting a test advance \"now\" explicitly. The time zone is reported as
-- 'utc'.
fromState :: (State UTCTime :> es) => Eff (Clock : es) a -> Eff es a
fromState = interpret_ $ \case
    Now -> State.get
    TimeZone -> pure utc


-- | Returns times from a pre-loaded list in order. Each 'now' call
-- pops the next item. Returns 'Nothing' prematurely if the list is empty when
-- a new time is requested.. The time zone is reported as 'utc'.
fromList :: [UTCTime] -> Eff (Clock : es) a -> Eff es (Maybe a)
fromList times =
    reinterpret_ (fmap rightToMaybe . Error.runErrorNoCallStack @() . State.evalState times) \case
        Now -> do
            res <- State.state \case
                [] -> (Nothing, [])
                t : ts -> (Just t, ts)
            case res of
                Nothing -> Error.throwError_ ()
                Just t -> pure t
        TimeZone -> pure utc
  where
    rightToMaybe = either (const Nothing) Just

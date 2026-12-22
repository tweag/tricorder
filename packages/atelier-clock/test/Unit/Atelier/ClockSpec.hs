module Unit.Atelier.ClockSpec
    ( unit_fromConst_now_returns_fixed_time
    , unit_fromConst_now_is_stable_across_calls
    , unit_fromConst_timeZone_is_utc
    , unit_fromState_now_reads_state
    , unit_fromState_now_follows_state_updates
    , unit_fromList_returns_times_in_order
    , unit_fromList_throws_when_exhausted
    , unit_fromList_timeZone_is_utc
    , unit_run_now_is_between_system_reads
    , unit_run_timeZone_matches_system
    )
where

import Control.Exception (try)
import Data.Time (UTCTime (..), fromGregorian, getCurrentTime)
import Data.Time.LocalTime (getCurrentTimeZone, utc)
import Effectful (runEff, runPureEff)
import Effectful.State.Static.Shared (evalState, put)
import Test.Tasty.HUnit (Assertion, assertBool, assertFailure, (@?=))

import Atelier.Clock qualified as Clock


t1, t2, t3 :: UTCTime
t1 = UTCTime (fromGregorian 2026 1 1) 0
t2 = UTCTime (fromGregorian 2026 6 15) 3600
t3 = UTCTime (fromGregorian 2026 12 31) 86399


unit_fromConst_now_returns_fixed_time :: Assertion
unit_fromConst_now_returns_fixed_time =
    runPureEff (Clock.fromConst t1 Clock.now) @?= t1


unit_fromConst_now_is_stable_across_calls :: Assertion
unit_fromConst_now_is_stable_across_calls =
    runPureEff (Clock.fromConst t1 ((,) <$> Clock.now <*> Clock.now)) @?= (t1, t1)


unit_fromConst_timeZone_is_utc :: Assertion
unit_fromConst_timeZone_is_utc =
    runPureEff (Clock.fromConst t1 Clock.timeZone) @?= utc


unit_fromState_now_reads_state :: Assertion
unit_fromState_now_reads_state =
    runPureEff (evalState t2 (Clock.fromState Clock.now)) @?= t2


unit_fromState_now_follows_state_updates :: Assertion
unit_fromState_now_follows_state_updates = do
    let result = runPureEff . evalState t1 . Clock.fromState $ do
            a <- Clock.now
            put t3
            b <- Clock.now
            pure (a, b)
    result @?= (t1, t3)


unit_fromList_returns_times_in_order :: Assertion
unit_fromList_returns_times_in_order = do
    let result = runPureEff . Clock.fromList [t1, t2, t3] $ do
            a <- Clock.now
            b <- Clock.now
            c <- Clock.now
            pure [a, b, c]
    result @?= [t1, t2, t3]


unit_fromList_throws_when_exhausted :: Assertion
unit_fromList_throws_when_exhausted = do
    r <- try @IOError . runEff . Clock.fromList [t1] $ do
        _ <- Clock.now
        Clock.now
    case r of
        Left _ -> pure ()
        Right t -> assertFailure $ "expected exception, got " <> show t


unit_fromList_timeZone_is_utc :: Assertion
unit_fromList_timeZone_is_utc =
    runPureEff (Clock.fromList [] Clock.timeZone) @?= utc


unit_run_now_is_between_system_reads :: Assertion
unit_run_now_is_between_system_reads = do
    before <- getCurrentTime
    t <- runEff $ Clock.run Clock.now
    after <- getCurrentTime
    assertBool "now should not precede earlier system read" (t >= before)
    assertBool "now should not follow later system read" (t <= after)


unit_run_timeZone_matches_system :: Assertion
unit_run_timeZone_matches_system = do
    expected <- getCurrentTimeZone
    actual <- runEff $ Clock.run Clock.timeZone
    actual @?= expected

{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE TypeApplications #-}

module Unit.Atelier.DelaySpec
    ( unit_runNoOp_wait_returns_immediately
    , unit_runNoOp_every_runs_action_repeatedly
    , unit_runIO_wait_blocks_for_duration
    , unit_runIO_every_runs_action_before_first_wait
    )
where

import Control.Monad.IO.Class (liftIO)
import Data.IORef (modifyIORef', newIORef, readIORef)
import Data.Time.Units (Hour, Millisecond)
import Effectful (runEff, runPureEff)
import Effectful.Concurrent (runConcurrent)
import Effectful.Error.Static (runErrorNoCallStack, throwError)
import Effectful.State.Static.Local (execState, get, modify)
import GHC.Clock (getMonotonicTime)
import System.Timeout (timeout)
import Test.Tasty.HUnit (Assertion, assertBool, (@?=))

import Atelier.Delay (every, runIO, runNoOp, wait)


unit_runNoOp_wait_returns_immediately :: Assertion
unit_runNoOp_wait_returns_immediately = do
    result <- timeout 1_000_000 $ runEff $ runNoOp $ wait (1 :: Hour)
    result @?= Just ()


unit_runNoOp_every_runs_action_repeatedly :: Assertion
unit_runNoOp_every_runs_action_repeatedly = do
    let count =
            runPureEff
                . execState (0 :: Int)
                . runErrorNoCallStack @()
                . runNoOp
                $ every (1 :: Hour) do
                    modify @Int (+ 1)
                    n <- get @Int
                    if n >= 5 then throwError () else pure ()
    count @?= 5


unit_runIO_wait_blocks_for_duration :: Assertion
unit_runIO_wait_blocks_for_duration = do
    start <- getMonotonicTime
    runEff $ runConcurrent $ runIO $ wait (50 :: Millisecond)
    end <- getMonotonicTime
    assertBool "expected wait to last at least 50ms" (end - start >= 0.05)


unit_runIO_every_runs_action_before_first_wait :: Assertion
unit_runIO_every_runs_action_before_first_wait = do
    -- The action runs immediately, so even with a long delay the first
    -- iteration happens before the timeout interrupts the loop.
    ref <- newIORef (0 :: Int)
    _ <-
        timeout 200_000
            . runEff
            . runConcurrent
            . runIO
            $ every (1 :: Hour) (liftIO $ modifyIORef' ref (+ 1))
    readIORef ref >>= (@?= 1)

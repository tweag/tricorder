{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE TypeFamilies #-}

-- |
-- Module      : Atelier.Delay
-- Description : Effect for delaying action using time-units types.
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
module Atelier.Delay
    ( Delay
    , wait
    , every
    , runIO
    , runNoOp
    )
where

import Control.Monad (forever)
import Data.Time.Units (TimeUnit, toMicroseconds)
import Data.Void (Void)
import Effectful (Dispatch (..), DispatchOf, Eff, Effect, (:>))
import Effectful.Concurrent (Concurrent, threadDelay)
import Effectful.Dispatch.Dynamic (interpret_, send)


-- | Effect for suspending execution for a given duration.
data Delay :: Effect where
    Wait :: (TimeUnit t) => t -> Delay m ()


type instance DispatchOf Delay = 'Dynamic


-- | Halt the thread and wait for the passed duration before continuing.
wait :: (Delay :> es, TimeUnit t) => t -> Eff es ()
wait = send . Wait


-- | Runs an action repeatedly, waiting the given duration in between each
-- execution, starting immediately.
every :: (Delay :> es, TimeUnit t) => t -> Eff es () -> Eff es Void
every delay action = forever do
    action
    wait delay


-- | Interpret 'Delay' using real thread delays.
runIO :: (Concurrent :> es) => Eff (Delay : es) a -> Eff es a
runIO = interpret_ \(Wait delay) ->
    threadDelay $ fromIntegral $ toMicroseconds delay


-- | Delay interpreter that makes every 'wait' return immediately.
runNoOp :: Eff (Delay : es) a -> Eff es a
runNoOp = interpret_ \(Wait _) -> pure ()

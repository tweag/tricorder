{-# OPTIONS_GHC -Wno-partial-fields #-}

-- |
-- Module      : Atelier.FSNotify
-- Description : "System.FSNotify" lifted for use with "Effectful" and
--               "Atelier.FileSystem.Path".
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
--
-- "System.FSNotify" lifted for use with "Effectful" and
-- "Atelier.FileSystem.Path".
module Atelier.FSNotify
    ( -- * Effect
      FSNotify
    , run

      -- * Events
    , Event (..)
    , FSNotify.EventIsDirectory (..)
    , EventChannel
    , Action
    , ActionPredicate

      -- * Starting/Stopping
    , FSNotify.WatchManager
    , withManager
    , startManager
    , stopManager

      -- * Configuration
    , FSNotify.defaultConfig
    , FSNotify.WatchConfig
    , FSNotify.confWatchMode
    , FSNotify.confThreadingMode
    , FSNotify.confOnHandlerException
    , FSNotify.WatchMode (..)
    , FSNotify.ThreadingMode (..)

      -- * Lower level
    , withManagerConf
    , startManagerConf
    , StopListening

      -- * Watching
    , watchDir
    , watchDirChan
    , watchTree
    , watchTreeChan
    )
where

import Control.Concurrent (Chan, newChan, readChan, writeChan)
import Effectful (Dispatch (..), DispatchOf, Effect, IOE, Limit (..), Persistence (..))
import Effectful.Dispatch.Static
    ( SideEffects (..)
    , StaticRep
    , concUnliftIO
    , evalStaticRep
    , getStaticRep
    , unsafeEff
    , unsafeEff_
    )

import Atelier.FileSystem.Path qualified as Path
import Control.Concurrent qualified as Concurrent
import System.FSNotify qualified as FSNotify

import Atelier.FSNotify.Event (Event (..))

import Atelier.FSNotify.Event qualified as Event


data FSNotify :: Effect


type instance DispatchOf FSNotify = Static 'WithSideEffects


data instance StaticRep FSNotify = FSNotify


type EventChannel = Chan Event


-- | 'System.FSNotify.Action' lifted to 'Eff'.
type Action es = Event -> Eff es ()


-- | 'System.FSNotify.ActionPredicate' using this module's 'Event'.
type ActionPredicate = Event -> Bool


-- | 'System.FSNotify.StopListening' lifted to 'Eff'.
type StopListening es = Eff es ()


withManager :: (FSNotify :> es) => (FSNotify.WatchManager -> Eff es a) -> Eff es a
withManager act = do
    FSNotify <- getStaticRep
    unsafeEff \env ->
        concUnliftIO env Persistent Unlimited \unlift ->
            FSNotify.withManager (unlift . act)


startManager :: (FSNotify :> es) => Eff es FSNotify.WatchManager
startManager = do
    FSNotify <- getStaticRep
    unsafeEff_ $ FSNotify.startManager


stopManager :: (FSNotify :> es) => FSNotify.WatchManager -> Eff es ()
stopManager manager = do
    FSNotify <- getStaticRep
    unsafeEff_ $ FSNotify.stopManager manager


withManagerConf
    :: (FSNotify :> es) => FSNotify.WatchConfig -> (FSNotify.WatchManager -> Eff es a) -> Eff es a
withManagerConf conf act = do
    FSNotify <- getStaticRep
    unsafeEff \env ->
        concUnliftIO env Persistent Unlimited \unlift ->
            FSNotify.withManagerConf conf (unlift . act)


startManagerConf :: (FSNotify :> es) => FSNotify.WatchConfig -> Eff es FSNotify.WatchManager
startManagerConf config = do
    FSNotify <- getStaticRep
    unsafeEff_ $ FSNotify.startManagerConf config


watchDir
    :: (FSNotify :> es)
    => FSNotify.WatchManager
    -> Path.Absolute
    -> ActionPredicate
    -> Action es
    -> Eff es (StopListening es)
watchDir watchManager filePath actionPredicate action = do
    FSNotify <- getStaticRep
    unsafeEff \env ->
        concUnliftIO env Persistent Unlimited \unlift ->
            unsafeEff_
                <$> FSNotify.watchDir
                    watchManager
                    (Path.toFilePath filePath)
                    (actionPredicate . Event.fromFSNotifyEvent)
                    (unlift . action . Event.fromFSNotifyEvent)


watchDirChan
    :: (FSNotify :> es)
    => FSNotify.WatchManager
    -> Path.Absolute
    -> ActionPredicate
    -> EventChannel
    -> Eff es (StopListening es)
watchDirChan watchManager filePath actionPredicate eventChannel = do
    FSNotify <- getStaticRep
    unsafeEff_ $ do
        chan <- newChan
        thread <-
            Concurrent.forkIO . forever
                $ (readChan chan >>= writeChan eventChannel . Event.fromFSNotifyEvent)
        stopListening <-
            FSNotify.watchDirChan
                watchManager
                (Path.toFilePath filePath)
                (actionPredicate . Event.fromFSNotifyEvent)
                chan
        pure $ unsafeEff_ do
            stopListening
            Concurrent.killThread thread


watchTree
    :: (FSNotify :> es)
    => FSNotify.WatchManager
    -> Path.Absolute
    -> ActionPredicate
    -> Action es
    -> Eff es (StopListening es)
watchTree watchManager filePath actionPredicate action = do
    FSNotify <- getStaticRep
    unsafeEff \env ->
        concUnliftIO env Persistent Unlimited \unlift ->
            unsafeEff_
                <$> FSNotify.watchTree
                    watchManager
                    (Path.toFilePath filePath)
                    (actionPredicate . Event.fromFSNotifyEvent)
                    (unlift . action . Event.fromFSNotifyEvent)


watchTreeChan
    :: (FSNotify :> es)
    => FSNotify.WatchManager
    -> Path.Absolute
    -> ActionPredicate
    -> EventChannel
    -> Eff es (StopListening es)
watchTreeChan watchManager filePath actionPredicate eventChannel = do
    FSNotify <- getStaticRep
    unsafeEff_ do
        chan <- newChan
        thread <-
            Concurrent.forkIO . forever $ readChan chan >>= writeChan eventChannel . Event.fromFSNotifyEvent
        stopListening <-
            FSNotify.watchTreeChan
                watchManager
                (Path.toFilePath filePath)
                (actionPredicate . Event.fromFSNotifyEvent)
                chan
        pure $ unsafeEff_ do
            stopListening
            Concurrent.killThread thread


run :: (IOE :> es) => Eff (FSNotify : es) a -> Eff es a
run = evalStaticRep FSNotify

{-# OPTIONS_GHC -Wno-redundant-constraints #-}

-- |
-- Module      : Atelier.FSNotify.Devel
-- Description : "System.FSNotify.Devel" lifted for use with "Effectful" and
--               "Atelier.FileSystem.Path".
-- Copyright   : (c) <Tweag> 2026
-- License     : MIT
-- Maintainer  : <victor.bakke@tweag.io>
--
-- Functions from "System.FSNotify.Devel" lifted to use 'Eff'.
module Atelier.FSNotify.Devel
    ( treeExtAny
    , treeExtExists
    , doAllEvents
    , allEvents
    , existsEvents
    )
where

import Effectful (Limit (..), Persistence (..))
import Effectful.Dispatch.Static (concUnliftIO, unsafeEff, unsafeEff_)

import Atelier.FileSystem.Path qualified as Path
import Atelier.FileSystem.Path.Internal qualified as Path.Internal
import System.FSNotify.Devel qualified as FSNotify.Devel

import Atelier.FSNotify (Event, FSNotify, StopListening, WatchManager)

import Atelier.FSNotify.Event qualified as Event


-- | Lifted 'System.FSNotify.Devel.treeExtAny'.
treeExtAny
    :: (FSNotify :> es)
    => WatchManager -> FilePath -> Text -> (FilePath -> Eff es ()) -> Eff es (StopListening es)
treeExtAny manager path extension action = unsafeEff \env ->
    concUnliftIO env Persistent Unlimited \unlift ->
        unsafeEff_ <$> FSNotify.Devel.treeExtAny manager path extension (\fp -> unlift $ action fp)


-- | Lifted 'System.FSNotify.Devel.treeExtExists'.
treeExtExists
    :: (FSNotify :> es)
    => WatchManager -> FilePath -> Text -> (FilePath -> Eff es ()) -> Eff es (StopListening es)
treeExtExists manager path extension action = unsafeEff \env ->
    concUnliftIO env Persistent Unlimited \unlift ->
        unsafeEff_ <$> FSNotify.Devel.treeExtExists manager path extension (\fp -> unlift $ action fp)


-- | 'System.FSNotify.Devel.doAllEvents' converted to use 'Path.Absolute'.
doAllEvents :: (Monad m) => (Path.Absolute -> m ()) -> Event -> m ()
doAllEvents f = FSNotify.Devel.doAllEvents (f . Path.Internal.UnsafeMkAbsolute) . Event.toFSNotifyEvent


-- | 'System.FSNotify.Devel.allEvents' converted to use 'Path.Absolute'.
allEvents :: (Path.Absolute -> Bool) -> Event -> Bool
allEvents p = FSNotify.Devel.allEvents (p . Path.Internal.UnsafeMkAbsolute) . Event.toFSNotifyEvent


-- | 'System.FSNotify.Devel.existsEvents' converted to use 'Path.Absolute'.
existsEvents :: (Path.Absolute -> Bool) -> Event -> Bool
existsEvents p = FSNotify.Devel.existsEvents (p . Path.Internal.UnsafeMkAbsolute) . Event.toFSNotifyEvent

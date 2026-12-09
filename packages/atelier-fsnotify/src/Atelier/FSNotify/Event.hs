{-# OPTIONS_GHC -Wno-partial-fields #-}

module Atelier.FSNotify.Event
    ( Event (..)
    , fromFSNotifyEvent
    , toFSNotifyEvent
    )
where

import Data.Time (UTCTime)

import Atelier.FileSystem.Path qualified as Path
import Atelier.FileSystem.Path.Internal qualified as Path.Internal
import System.FSNotify qualified as FSNotify


data Event
    = Added
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | Modified
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | ModifiedAttributes
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | Removed
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | WatchedDirectoryRemoved
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | CloseWrite
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        }
    | Unknown
        { eventPath :: Path.Absolute
        , eventTime :: UTCTime
        , eventIsDirectory :: FSNotify.EventIsDirectory
        , eventString :: String
        }
    deriving stock (Eq, Show)


fromFSNotifyEvent :: FSNotify.Event -> Event
fromFSNotifyEvent = \case
    FSNotify.Added {eventPath, eventTime, eventIsDirectory} ->
        Added
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.Modified {eventPath, eventTime, eventIsDirectory} ->
        Modified
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.ModifiedAttributes {eventPath, eventTime, eventIsDirectory} ->
        ModifiedAttributes
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.Removed {eventPath, eventTime, eventIsDirectory} ->
        Removed
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.WatchedDirectoryRemoved {eventPath, eventTime, eventIsDirectory} ->
        WatchedDirectoryRemoved
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.CloseWrite {eventPath, eventTime, eventIsDirectory} ->
        CloseWrite
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            }
    FSNotify.Unknown {eventPath, eventTime, eventIsDirectory, eventString} ->
        Unknown
            { eventPath = Path.Internal.UnsafeMkAbsolute eventPath
            , eventTime
            , eventIsDirectory
            , eventString
            }


toFSNotifyEvent :: Event -> FSNotify.Event
toFSNotifyEvent = \case
    Added {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.Added
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    Modified {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.Modified
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    ModifiedAttributes {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.ModifiedAttributes
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    Removed {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.Removed
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    WatchedDirectoryRemoved {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.WatchedDirectoryRemoved
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    CloseWrite {eventPath, eventTime, eventIsDirectory} ->
        FSNotify.CloseWrite
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            }
    Unknown {eventPath, eventTime, eventIsDirectory, eventString} ->
        FSNotify.Unknown
            { eventPath = Path.toFilePath eventPath
            , eventTime
            , eventIsDirectory
            , eventString
            }

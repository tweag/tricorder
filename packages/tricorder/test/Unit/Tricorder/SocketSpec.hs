module Unit.Tricorder.SocketSpec (test_Socket) where

import Atelier.Effects.Handles (Handles)
import Effectful (IOE, runEff)
import Effectful.Exception (trySync)
import Effectful.FileSystem (FileSystem, runFileSystem)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))

import Atelier.Effects.Handles qualified as Handles
import Atelier.FileSystem.File qualified as File
import Atelier.FileSystem.Path qualified as Path

import Tricorder.Socket.Client (isDaemonReady)
import Tricorder.Socket.UnixSocket (UnixSocket)

import Tricorder.Socket.UnixSocket qualified as UnixSocket


test_Socket :: TestTree
test_Socket =
    testGroup
        "Socket"
        [ testGroup "isDaemonReady" testReady
        ]


--------------------------------------------------------------------------------
-- isDaemonReady (real IO interpreter)
--------------------------------------------------------------------------------

testReady :: [TestTree]
testReady =
    [ testCase "returns False when nothing is listening on the path" do
        -- A connect to a non-existent socket must be caught, not thrown: this is
        -- the race the start/status path hit before the socket was bound.
        result <- runIO' $ isDaemonReady (Path.absolute @"/tmp/tricorder-isdaemonready-absent.sock")
        result @?= False
    , testCase "returns True once a socket is bound and listening" do
        let path = Path.absolute @"/tmp/tricorder-isdaemonready-bound.sock"
        result <- runIO' do
            void $ trySync $ File.remove path
            _ <- UnixSocket.bind path
            isDaemonReady path
        runIO' $ void $ trySync $ File.remove path
        result @?= True
    ]


--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- | Run socket operations against the real IO interpreter.
runIO' :: Eff '[UnixSocket, Handles, FileSystem, IOE] a -> IO a
runIO' = runEff . runFileSystem . Handles.run . UnixSocket.runIO

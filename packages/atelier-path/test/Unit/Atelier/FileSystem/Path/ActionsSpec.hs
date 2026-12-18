-- | Tests for the functions in "Atelier.FileSystem.Path" that touch the file
-- system.
module Unit.Atelier.FileSystem.Path.ActionsSpec (test_Actions) where

import Prelude hiding (Any (..))

import Control.Exception (bracket)
import Data.Unique (hashUnique, newUnique)
import Effectful (runEff)
import Effectful.FileSystem (runFileSystem)
import System.Directory
    ( createDirectoryIfMissing
    , createFileLink
    , doesPathExist
    , getCurrentDirectory
    , getTemporaryDirectory
    , removeDirectoryRecursive
    )
import System.IO (readFile, writeFile)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))

import Atelier.FileSystem.Path
    ( Absolute
    , rel
    , (</>)
    )

import Atelier.FileSystem.Path qualified as Path
import System.FilePath qualified as FilePath


test_Actions :: TestTree
test_Actions =
    testGroup
        "Atelier.FileSystem.Path (file system)"
        [ testGroup
            "exists"
            [ testCase "is True for an existing file" do
                withTempDir \dir -> do
                    writeFile (Path.toFilePath (dir </> rel @"f")) ""
                    run (Path.exists (dir </> rel @"f")) >>= (@?= True)
            , testCase "is True for an existing directory" do
                withTempDir \dir ->
                    run (Path.exists dir) >>= (@?= True)
            , testCase "is False for a missing path" do
                withTempDir \dir ->
                    run (Path.exists (dir </> rel @"missing")) >>= (@?= False)
            ]
        , testGroup
            "removeForcibly"
            [ testCase "removes a file" do
                withTempDir \dir -> do
                    let p = dir </> rel @"f"
                    writeFile (Path.toFilePath p) ""
                    run (Path.removeForcibly p)
                    doesPathExist (Path.toFilePath p) >>= (@?= False)
            , testCase "removes a directory recursively" do
                withTempDir \dir -> do
                    let d = dir </> rel @"d"
                    createDirectoryIfMissing True (Path.toFilePath (d </> rel @"sub"))
                    run (Path.removeForcibly d)
                    doesPathExist (Path.toFilePath d) >>= (@?= False)
            , testCase "does nothing for a missing path" do
                withTempDir \dir ->
                    run (Path.removeForcibly (dir </> rel @"missing"))
            ]
        , testGroup
            "rename"
            [ testCase "moves a file" do
                withTempDir \dir -> do
                    let from = dir </> rel @"a"
                        to = dir </> rel @"b"
                    writeFile (Path.toFilePath from) "content"
                    run (Path.rename from to)
                    doesPathExist (Path.toFilePath from) >>= (@?= False)
                    readFile (Path.toFilePath to) >>= (@?= "content")
            ]
        , testGroup
            "canonicalize"
            [ testCase "resolves .. and ." do
                withTempDir \dir -> do
                    createDirectoryIfMissing True (Path.toFilePath (dir </> rel @"a"))
                    expected <- run (Path.canonicalize (dir </> rel @"a"))
                    run (Path.canonicalize (dir </> rel @"a/../a/.")) >>= (@?= expected)
            , testCase "resolves symlinks" do
                withTempDir \dir -> do
                    let target = dir </> rel @"target"
                        link = dir </> rel @"link"
                    writeFile (Path.toFilePath target) ""
                    createFileLink (Path.toFilePath target) (Path.toFilePath link)
                    expectedTarget <- run (Path.canonicalize target)
                    run (Path.canonicalize link) >>= (@?= expectedTarget)
            ]
        , testGroup
            "makeAbsolute"
            [ testCase "prefixes the current directory" do
                cwd <- getCurrentDirectory
                Path.toFilePath <$> run (Path.makeAbsolute (rel @"foo/bar"))
                    >>= (@?= cwd FilePath.</> "foo/bar")
            ]
        , testGroup
            "makeRelativeToCurrentDirectory"
            [ testCase "strips the current directory" do
                cwd <- getCurrentDirectory
                p <- either (fail . toString) pure $ Path.fromFilePath @Absolute (cwd FilePath.</> "foo/bar")
                run (Path.makeRelativeToCurrentDirectory p) >>= (@?= rel @"foo/bar")
            , testCase "round-trips with makeAbsolute" do
                run (Path.makeRelativeToCurrentDirectory =<< Path.makeAbsolute (rel @"x/y"))
                    >>= (@?= rel @"x/y")
            ]
        ]
  where
    run = runEff . runFileSystem


-- | Run an action with a fresh temporary directory, removed afterwards.
withTempDir :: (Absolute -> IO a) -> IO a
withTempDir act = do
    tmp <- getTemporaryDirectory
    bracket
        ( do
            n <- newUnique
            let dir = tmp FilePath.</> ("atelier-path-test-" <> show (hashUnique n))
            createDirectoryIfMissing True dir
            pure dir
        )
        removeDirectoryRecursive
        \dir -> either (fail . toString) act $ Path.fromFilePath dir

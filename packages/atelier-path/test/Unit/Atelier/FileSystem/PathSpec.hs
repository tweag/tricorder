module Unit.Atelier.FileSystem.PathSpec (test_Path) where

import Prelude hiding (Any (..), abs)

import Data.Aeson (decode, encode)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))

import Atelier.FileSystem.Path
    ( Absolute
    , Any (..)
    , Relative
    , abs
    , fromFilePath
    , rel
    , toFilePath
    , (</>)
    )

import Atelier.FileSystem.Path qualified as Path


test_Path :: TestTree
test_Path =
    testGroup
        "Atelier.FileSystem.Path"
        [ testGroup
            "constructors"
            [ testCase "absolute keeps the symbol" do
                toFilePath (abs @"/usr/bin") @?= "/usr/bin"
            , testCase "relative keeps the symbol" do
                toFilePath (rel @"foo/bar") @?= "foo/bar"
            , testCase "aliases agree with the long names" do
                Path.absolute @"/a" @?= abs @"/a"
                Path.relative @"a" @?= rel @"a"
            ]
        , testGroup
            "fromFilePath"
            [ testCase "Absolute accepts absolute paths" do
                fromFilePath @Absolute "/foo" @?= Right (abs @"/foo")
            , testCase "Absolute rejects relative paths" do
                fromFilePath @Absolute "foo" @?= Left "passed path is not absolute"
            , testCase "Relative accepts relative paths" do
                fromFilePath @Relative "foo" @?= Right (rel @"foo")
            , testCase "Relative rejects absolute paths" do
                fromFilePath @Relative "/foo" @?= Left "passed path is not relative"
            , testCase "Any picks Absolute for a leading slash" do
                fromFilePath @Any "/foo" @?= Right (Absolute (abs @"/foo"))
            , testCase "Any picks Relative otherwise" do
                fromFilePath @Any "foo" @?= Right (Relative (rel @"foo"))
            ]
        , testGroup
            "combining"
            [ testCase "</> appends a relative path to an absolute one" do
                abs @"/foo" </> rel @"bar/baz" @?= abs @"/foo/bar/baz"
            , testCase "</> appends a relative path to a relative one" do
                rel @"foo" </> rel @"bar" @?= rel @"foo/bar"
            , testCase "joinPath joins segments" do
                Path.joinPath (abs @"/") [rel @"directory/", rel @"file.ext"]
                    @?= abs @"/directory/file.ext"
            , testCase "</> works through Any" do
                Absolute (abs @"/foo") </> rel @"bar" @?= Absolute (abs @"/foo/bar")
            ]
        , testGroup
            "file names and directories"
            [ testCase "takeFileName" do
                Path.takeFileName (abs @"/foo/bar.txt") @?= rel @"bar.txt"
            , testCase "takeBaseName" do
                Path.takeBaseName (abs @"/foo/bar.txt") @?= "bar"
            , testCase "takeDirectory" do
                Path.takeDirectory (abs @"/foo/bar.txt") @?= abs @"/foo"
            , testCase "takeDirectory of a relative path stays relative" do
                Path.takeDirectory (rel @"foo/bar") @?= rel @"foo"
            , testCase "dropFileName leaves the trailing separator" do
                Path.dropFileName (abs @"/foo/bar.txt") @?= abs @"/foo/"
            , testCase "splitFileName" do
                Path.splitFileName (abs @"/foo/bar.txt") @?= (abs @"/foo/", rel @"bar.txt")
            , testCase "replaceFileName" do
                Path.replaceFileName (abs @"/foo/bar.txt") (rel @"baz.md") @?= abs @"/foo/baz.md"
            , testCase "replaceBaseName" do
                Path.replaceBaseName (abs @"/foo/bar.txt") "baz" @?= abs @"/foo/baz.txt"
            , testCase "replaceDirectory" do
                Path.replaceDirectory (abs @"/foo/bar.txt") (abs @"/other") @?= abs @"/other/bar.txt"
            ]
        , testGroup
            "splitting"
            [ testCase "splitPath keeps the root absolute" do
                Path.splitPath (abs @"/directory/file.ext")
                    @?= (abs @"/", [rel @"directory/", rel @"file.ext"])
            , testCase "splitPath on a relative path" do
                Path.splitPath (rel @"test/item/file")
                    @?= (rel @"test/", [rel @"item/", rel @"file"])
            , testCase "splitDirectories strips separators" do
                Path.splitDirectories (abs @"/test///file")
                    @?= (abs @"/", [rel @"test", rel @"file"])
            , testCase "splitPath and joinPath round-trip" do
                uncurry Path.joinPath (Path.splitPath (abs @"/a/b/c")) @?= abs @"/a/b/c"
            ]
        , testGroup
            "extensions"
            [ testCase "takeExtension" do
                Path.takeExtension (abs @"/foo/bar.txt") @?= ".txt"
            , testCase "takeExtensions" do
                Path.takeExtensions (rel @"file.tar.gz") @?= ".tar.gz"
            , testCase "hasExtension" do
                Path.hasExtension (abs @"/foo/bar.txt") @?= True
                Path.hasExtension (abs @"/foo/bar") @?= False
            , testCase "-<.> replaces the extension" do
                abs @"/foo/bar.txt" Path.-<.> "md" @?= abs @"/foo/bar.md"
            , testCase "<.> adds an extension" do
                abs @"/foo/bar" Path.<.> "txt" @?= abs @"/foo/bar.txt"
            , testCase "dropExtension" do
                Path.dropExtension (rel @"foo/bar.txt") @?= rel @"foo/bar"
            , testCase "dropExtensions" do
                Path.dropExtensions (rel @"file.tar.gz") @?= rel @"file"
            , testCase "splitExtension" do
                Path.splitExtension (abs @"/foo/bar.txt") @?= (abs @"/foo/bar", ".txt")
            , testCase "replaceExtensions" do
                Path.replaceExtensions (rel @"file.fred.bob") "tar.gz" @?= rel @"file.tar.gz"
            , testCase "isExtensionOf" do
                Path.isExtensionOf "png" (abs @"/dir/file.png") @?= True
                Path.isExtensionOf "ar.gz" (rel @"bar/foo.tar.gz") @?= False
            , testCase "stripExtension" do
                Path.stripExtension "txt" (abs @"/foo/bar.txt") @?= Just (abs @"/foo/bar")
                Path.stripExtension "md" (abs @"/foo/bar.txt") @?= Nothing
            ]
        , testGroup
            "prefix and suffix"
            [ testCase "isPrefixOf: parent directory" do
                abs @"/foo" `Path.isPrefixOf` abs @"/foo/bar" @?= True
            , testCase "isPrefixOf: trailing slash" do
                rel @"foo/" `Path.isPrefixOf` rel @"foo/bar" @?= True
            , testCase "isPrefixOf: sibling" do
                abs @"/foo/bar" `Path.isPrefixOf` abs @"/foo/quack" @?= False
            , testCase "isPrefixOf: partial component is not a prefix" do
                abs @"/foo" `Path.isPrefixOf` abs @"/foobar" @?= False
            , testCase "isSuffixOf" do
                rel @"bar" `Path.isSuffixOf` abs @"/foo/bar" @?= True
                rel @"bar" `Path.isSuffixOf` abs @"/foo/bar/baz" @?= False
            , testCase "Any: mixed kinds are never prefixes" do
                Absolute (abs @"/foo") `Path.isPrefixOf` Relative (rel @"foo/bar") @?= False
            ]
        , testGroup
            "normalisation and equality"
            [ testCase "normalise removes ./ and doubled slashes" do
                Path.normalise (abs @"/file/./test//x") @?= abs @"/file/test/x"
            , testCase "normalise keeps .." do
                Path.normalise (abs @"/a/../c") @?= abs @"/a/../c"
            , testCase "equal ignores a trailing slash" do
                Path.equal (rel @"foo") (rel @"foo/") @?= True
            , testCase "equal does not expand .." do
                Path.equal (abs @"/a/../c") (abs @"/c") @?= False
            , testCase "Any: different kinds are never equal" do
                Path.equal (Absolute (abs @"/foo")) (Relative (rel @"foo")) @?= False
            , testCase "isValid" do
                Path.isValid (abs @"/foo/bar") @?= True
                Path.isValid (rel @"") @?= False
            ]
        , testGroup
            "trailing separators"
            [ testCase "add" do
                Path.addTrailingPathSeparator (abs @"/foo") @?= abs @"/foo/"
            , testCase "drop" do
                Path.dropTrailingPathSeparator (abs @"/foo/") @?= abs @"/foo"
            , testCase "has" do
                Path.hasTrailingPathSeparator (rel @"foo/") @?= True
                Path.hasTrailingPathSeparator (rel @"foo") @?= False
            ]
        , testGroup
            "makeRelative"
            [ testCase "strips the shared prefix" do
                Path.makeRelative (abs @"/a/b") (abs @"/a/b/c/d") @?= rel @"c/d"
            ]
        , testGroup
            "Any"
            [ testCase "withAny" do
                Path.withAny toFilePath (Relative (rel @"x/y")) @?= "x/y"
            , testCase "mapAny preserves the constructor" do
                Path.mapAny Path.takeDirectory (Absolute (abs @"/x/y")) @?= Absolute (abs @"/x")
                Path.mapAny Path.takeDirectory (Relative (rel @"x/y")) @?= Relative (rel @"x")
            ]
        , testGroup
            "JSON"
            [ testCase "Absolute encodes as a string" do
                encode (abs @"/foo") @?= "\"/foo\""
            , testCase "Relative round-trips" do
                decode (encode (rel @"foo/bar")) @?= Just (rel @"foo/bar")
            , testCase "Any round-trips" do
                decode (encode (Absolute (abs @"/foo"))) @?= Just (Absolute (abs @"/foo"))
            ]
        , testGroup
            "Read"
            [ testCase "Absolute" do
                readMaybe "\"/foo\"" @?= Just (abs @"/foo")
            , testCase "Absolute rejects relative strings" do
                readMaybe @Absolute "\"foo\"" @?= Nothing
            , testCase "Relative" do
                readMaybe "\"foo\"" @?= Just (rel @"foo")
            , testCase "Relative rejects absolute strings" do
                readMaybe @Relative "\"/foo\"" @?= Nothing
            ]
        ]

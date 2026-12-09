{-# LANGUAGE TypeApplications #-}

module Unit.Atelier.GlobSpec
    ( unit_glob_matches_absolute_pattern
    , unit_globDir1_matches_files_in_directory
    , unit_globDir1_matches_recursively
    , unit_globDir1_no_match_returns_empty
    , unit_globDir_returns_one_list_per_pattern
    , unit_globDirWith_reports_unmatched_entries
    , unit_match_pure_matching
    , unit_compile_isLiteral
    , unit_commonDirectory_splits_literal_prefix
    )
where

import Control.Exception (bracket)
import Effectful (runEff)
import System.Directory
    ( createDirectoryIfMissing
    , getTemporaryDirectory
    , removeDirectoryRecursive
    , removeFile
    )
import System.FilePath ((</>))
import System.IO (hClose, openTempFile, writeFile)
import Test.Tasty.HUnit (Assertion, assertFailure, (@?=))

import Atelier.FileSystem.Path qualified as Path
import Atelier.Glob qualified as Glob


-- | Create a fresh temporary directory tree, and remove it afterwards.
--
-- Layout:
--
-- > a.txt
-- > b.txt
-- > c.md
-- > sub/d.txt
-- > sub/deep/e.txt
withFixture :: (FilePath -> IO a) -> IO a
withFixture = bracket setup removeDirectoryRecursive
  where
    setup = do
        tmp <- getTemporaryDirectory
        (file, h) <- openTempFile tmp "atelier-glob-test"
        hClose h
        removeFile file
        let root = file
        createDirectoryIfMissing True (root </> "sub" </> "deep")
        mapM_
            (\f -> writeFile (root </> f) "")
            ["a.txt", "b.txt", "c.md", "sub" </> "d.txt", "sub" </> "deep" </> "e.txt"]
        pure root


absPath :: FilePath -> IO Path.Absolute
absPath fp = either (assertFailure . show) pure (Path.fromFilePath fp)


paths :: [Path.Absolute] -> [FilePath]
paths = sort . fmap Path.toFilePath


unit_glob_matches_absolute_pattern :: Assertion
unit_glob_matches_absolute_pattern = withFixture \root -> do
    result <- runEff . Glob.run $ Glob.glob (root </> "*.txt")
    paths result @?= [root </> "a.txt", root </> "b.txt"]


unit_globDir1_matches_files_in_directory :: Assertion
unit_globDir1_matches_files_in_directory = withFixture \root -> do
    dir <- absPath root
    result <- runEff . Glob.run $ Glob.globDir1 (Glob.compile "*.md") dir
    paths result @?= [root </> "c.md"]


unit_globDir1_matches_recursively :: Assertion
unit_globDir1_matches_recursively = withFixture \root -> do
    dir <- absPath root
    result <- runEff . Glob.run $ Glob.globDir1 (Glob.compile "**/*.txt") dir
    paths result
        @?= sort
            [ root </> "a.txt"
            , root </> "b.txt"
            , root </> "sub" </> "d.txt"
            , root </> "sub" </> "deep" </> "e.txt"
            ]


unit_globDir1_no_match_returns_empty :: Assertion
unit_globDir1_no_match_returns_empty = withFixture \root -> do
    dir <- absPath root
    result <- runEff . Glob.run $ Glob.globDir1 (Glob.compile "*.nope") dir
    result @?= []


unit_globDir_returns_one_list_per_pattern :: Assertion
unit_globDir_returns_one_list_per_pattern = withFixture \root -> do
    dir <- absPath root
    result <-
        runEff . Glob.run $
            Glob.globDir [Glob.compile "*.md", Glob.compile "sub/*.txt"] dir
    fmap paths result
        @?= [[root </> "c.md"], [root </> "sub" </> "d.txt"]]


unit_globDirWith_reports_unmatched_entries :: Assertion
unit_globDirWith_reports_unmatched_entries = withFixture \root -> do
    dir <- absPath root
    (matches, others) <-
        runEff . Glob.run $
            Glob.globDirWith
                (Glob.globDefault {Glob.includeUnmatched = True})
                [Glob.compile "*.md"]
                dir
    fmap paths matches @?= [[root </> "c.md"]]
    fmap paths others
        @?= Just
            [ root </> "a.txt"
            , root </> "b.txt"
            , root </> "sub"
            , root </> "sub" </> "d.txt"
            , root </> "sub" </> "deep"
            , root </> "sub" </> "deep" </> "e.txt"
            ]


unit_match_pure_matching :: Assertion
unit_match_pure_matching = do
    Glob.match (Glob.compile "*.hs") "Foo.hs" @?= True
    Glob.match (Glob.compile "*.hs") "Foo.lhs" @?= False
    Glob.match (Glob.compile "[ab]?.txt") "a1.txt" @?= True


unit_compile_isLiteral :: Assertion
unit_compile_isLiteral = do
    Glob.isLiteral (Glob.compile "foo.txt") @?= True
    Glob.isLiteral (Glob.compile "*.txt") @?= False


unit_commonDirectory_splits_literal_prefix :: Assertion
unit_commonDirectory_splits_literal_prefix = do
    let (dir, rest) = Glob.commonDirectory (Glob.compile "foo/bar/*.hs")
    dir @?= "foo/bar/"
    Glob.decompile rest @?= "*.hs"

let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.tricorder = {
    src = ./.;
    versionFile = "packages/tricorder/version.nix";
    description = ''
      tricorder rebuilds your Haskell project continuously and surfaces build
      status, diagnostics, test results, and documentation - for developers and
      LLM coding agents. Like ghcid and ghciwatch it reloads on every change,
      but builds run in a background daemon so multiple clients (an interactive
      TUI, a status CLI, an agent skill) share a single build state without
      triggering redundant rebuilds. It discovers components across
      multi-package cabal.project workspaces automatically and ships
      context-friendly output for agentic use via the CLI.
    '';
    cabal = {
      paths = true;
      author = common.author.original;
      meta = {
        synopsis = "Continuous Haskell build status, diagnostics, and tests via a shared daemon";
        category = "Development";
      };
      inherit (common) default-extensions;

      dependencies = [
        config.packages.atelier-core.dep.minor
        config.packages.atelier-filesystem.dep.minor
        config.packages.atelier-path.dep.minor
        config.packages.atelier-typed-process.dep.minor
        config.packages.tricorder-types.dep.minor
      ]
      ++ depList [
        "Cabal"
        "Cabal-syntax"
        "Glob"
        "aeson"
        "autodocodec"
        "brick"
        "bytestring"
        "casing"
        "containers"
        "data-default"
        "directory"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "effectful-th"
        "filepath"
        "hashable"
        "megaparsec"
        "mtl"
        "network"
        "optparse-applicative"
        "process"
        "regex-tdfa"
        "relude"
        "req"
        "stm"
        "tar"
        "template-haskell"
        "text"
        "time"
        "time-units"
        "unix"
        "vty"
        "vty-crossplatform"
        "yaml"
        "zlib"
      ];
    };
    library = {
      enable = true;
    };
    executables = {
      tricorder.source-dirs = "app";
      tricorder-daemon.source-dirs = "daemon";
      tricorder-help.source-dirs = "help";
    };
    test = {
      enable = true;
      inherit (common.test-suite.with-effectful) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "tasty"
        "tasty-discover"
        "tasty-hunit"
        "typed-process"
      ];
    };
  };
}

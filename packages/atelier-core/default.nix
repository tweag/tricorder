let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.atelier-core = {
    src = ./.;
    versionFile = "packages/atelier-core/version.nix";
    description = ''
      Core effects and utilities for effect-based applications, built on
      Effectful — part of the atelier toolkit.
    '';
    cabal = {
      paths = true;
      author = common.author.original;
      dependencies = [
        config.packages.atelier-filesystem.dep.minor
        config.packages.atelier-path.dep.minor
        config.packages.atelier-typed-process.dep.minor
      ]
      ++ depList [
        "Glob"
        "aeson"
        "base64-bytestring"
        "bytestring"
        "casing"
        "containers"
        "daemons"
        "data-default"
        "directory"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "effectful-th"
        "filepath"
        "fsnotify"
        "http-api-data"
        "http-types"
        "ki"
        "list-t"
        "optparse-applicative"
        "process"
        "prometheus-client"
        "prometheus-metrics-ghc"
        "stm"
        "stm-containers"
        "text"
        "time"
        "time-units"
        "typed-process"
        "unagi-chan"
        "unix"
        "unordered-containers"
        "uuid"
        "wai"
        "warp"
      ];
      inherit (common) default-extensions;
      meta.synopsis = "Foundational Effectful-based effects and utilities";
    };
    library.enable = true;
    test = {
      enable = true;
      inherit (common.test-suite.with-effectful) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "hedgehog"
        "tasty"
        "tasty-discover"
        "tasty-hedgehog"
        "tasty-hunit"
      ];
    };
  };
}

let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.atelier-daemons = {
    src = ./.;
    versionFile = "packages/atelier-daemons/version.nix";
    description = ''
      Effects and utilities for running and managing daemons in programs using
      Effectful.
    '';
    cabal = {
      dependencies = [
        config.packages.atelier-filesystem.dep.minor
        config.packages.atelier-path.dep.minor
      ]
      ++ depList [
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "effectful-th"
        "process"
        "typed-process"
      ];
      meta = {
        when = common.options.when ++ [
          {
            condition = "!os(windows)";
            source-dirs = "unix";
            dependencies = [ "unix >=2.8 && <2.9" ];
          }
          {
            condition = "os(windows)";
            source-dirs = "windows";
            dependencies = [ "Win32 >=2.14 && <2.15" ];
          }
        ];
        synopsis = "Daemons for Effectful programs";
      };
    };
    library = {
      enable = true;
      component.other-modules = [ "Atelier.Daemons.KillProcess" ];
    };
    test = {
      enable = true;
      inherit (common) default-extensions;
      inherit (common.test-suite.with-effectful) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "directory"
        "filepath"
        "tasty"
        "tasty-discover"
        "tasty-hunit"
      ];
    };
  };
}

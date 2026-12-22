let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.atelier-fsnotify = {
    src = ./.;
    versionFile = "packages/atelier-fsnotify/version.nix";
    description = ''
      `fsnotify` lifted for use with `effectful`.
    '';
    cabal = {
      dependencies = [
        config.packages.atelier-path.dep.minor
      ]
      ++ depList [
        "effectful-core"
        "effectful-plugin"
        "fsnotify"
        "time"
      ];
      inherit (common) default-extensions;
      ghc-options = common.options.warnings;
      meta.synopsis = "fsnotify in Effectful";
    };
    library.enable = true;
    test = {
      enable = true;
      inherit (common.test-suite.bare) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "containers"
        "directory"
        "filepath"
        "tasty"
        "tasty-discover"
        "tasty-hunit"
      ];
    };
  };
}

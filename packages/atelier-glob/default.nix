let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.atelier-glob = {
    src = ./.;
    versionFile = "packages/atelier-glob/version.nix";
    description = ''
      Glob package lifted for use with effectful and atelier-path.
    '';

    cabal = {
      inherit (common) default-extensions;
      dependencies = [
        config.packages.atelier-path.dep.minor
      ]
      ++ depList [
        "Glob"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "effectful-th"
      ];
      meta.synopsis = "Glob for Effectful";
    };

    library.enable = true;

    test = {
      enable = true;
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

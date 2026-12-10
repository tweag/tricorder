let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{
  packages.atelier-delay = {
    src = ./.;
    versionFile = "packages/atelier-delay/version.nix";
    description = ''
      `threadDelay`-like effect for using `time-units` types when waiting with
      `effectful`.
    '';
    cabal = {
      ghc-options = common.options.warnings;
      prelude.enable = false;
      meta.synopsis = "Effectful Delay effect using time-units";
      dependencies = depList [
        "effectful"
        "effectful-core"
        "time-units"
      ];
    };
    library.enable = true;
    test = {
      enable = true;
      inherit (common.test-suite.bare) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "tasty"
        "tasty-discover"
        "tasty-hunit"
      ];
    };
  };
}

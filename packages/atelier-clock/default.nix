let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{
  packages.atelier-clock = {
    src = ./.;
    versionFile = "packages/atelier-clock/version.nix";
    description = ''
      Mockable Clock effect for querying the current time in effectful
      programs.
    '';

    cabal = {
      prelude.enable = false;
      dependencies = depList [
        "effectful-core"
        "effectful-plugin"
        "effectful-th"
        "time"
      ];
      meta.synopsis = "Dead-simple Clock effect for effectful programs";
    };

    library.enable = true;

    test = {
      enable = true;
      inherit (common.test-suite.with-effectful) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "tasty"
        "tasty-discover"
        "tasty-hunit"
      ];
    };
  };
}

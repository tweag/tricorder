let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{
  packages.atelier-time-units-json = {
    src = ./.;
    versionFile = "packages/atelier-time-units-json/version.nix";
    description = ''
      Utilities, types and functions for converting between and describing
      time.
    '';
    cabal = {
      inherit (common) default-extensions;
      ghc-options = common.options.warnings;
      meta.synopsis = "Newtypes for ease of deriving JSON instances for time-units types.";
      dependencies = depList [
        "aeson"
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

let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{
  packages.atelier-path = {
    src = ./.;
    versionFile = "packages/atelier-path/version.nix";
    description = ''
      Stricter types over FilePath to better distinguish between absolute and
      relative paths for the situations that need it, for use with the
      Effectful effect system.
    '';
    cabal = {
      inherit (common) default-extensions;
      dependencies = depList [
        "aeson"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "filepath"
      ];
      meta.synopsis = "Typed, distinct paths for disambiguating between absolute and relative paths, for use with Effectful";
    };
    library.enable = true;

    test = {
      enable = true;
      inherit (common.test-suite.bare) ghc-options;
      component.build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = depList [
        "aeson"
        "directory"
        "effectful"
        "filepath"
        "tasty"
        "tasty-hunit"
      ];
    };
  };
}

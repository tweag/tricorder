let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{
  packages.atelier-typed-process = {
    src = ./.;
    versionFile = "packages/atelier-typed-process/version.nix";
    description = ''
      Lifted functions from `typed-process` to use with the `effectful` effect
      system.
    '';
    cabal = {
      inherit (common) default-extensions;
      meta.synopsis = "typed-process lifted for use with effectful";
      dependencies = depList [
        "effectful-core"
        "effectful-plugin"
        "effectful"
        "bytestring"
        "typed-process"
      ];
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

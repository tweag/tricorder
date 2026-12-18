let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.tricorder-types = {
    src = ./.;
    versionFile = "packages/tricorder-types/version.nix";
    description = ''
      Shared domain types for various Tricorder components like
      [Tricorder itself](https://hackage.haskell.org/package/tricorder) and
      [tricorder-mcp](https://hackage.haskell.org/package/tricorder-mcp).
    '';
    cabal = {
      author = common.author.new;
      dependencies = [
        config.packages.atelier-core.dep.minor
      ]
      ++ depList [
        "aeson"
        "autodocodec"
        "autodocodec-schema"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "megaparsec"
        "optparse-applicative"
        "text"
        "yaml"
      ];
      inherit (common) default-extensions;
      ghc-options = common.options.warnings;
      meta = {
        synopsis = "Shared domain types for various Tricorder components";
        category = "Tricorder";
      };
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

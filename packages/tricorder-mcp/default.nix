let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.tricorder-mcp = {
    src = ./.;
    versionFile = "packages/tricorder-mcp/version.nix";
    description = ''
      Model Context Protocol server for Tricorder.
    '';
    cabal = {
      author = common.author.original;
      # `Tricorder.MCP.Main` imports `Paths_tricorder_mcp` for the server version.
      paths = true;
      dependencies = [
        config.packages.atelier-core.dep.minor
        config.packages.tricorder-types.dep.minor
      ]
      ++ depList [
        "bytestring"
        "directory"
        "effectful-core"
        "effectful-plugin"
        "mcp-server"
        "optparse-applicative"
        "process"
        "template-haskell"
        "typed-process"
        "unix"
      ];
      inherit (common) default-extensions;
      meta = {
        synopsis = "MCP server for Tricorder";
        category = "Development";
      };
    };

    library.enable = true;

    executable = {
      enable = true;
      source-dirs = "app";
    };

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

let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ config, ... }: {
  packages.atelier-filesystem = {
    src = ./.;
    versionFile = "packages/atelier-filesystem/version.nix";
    description = ''
      File system operations from `Effectful.FileSystem` converted to use
      `atelier-path`'s paths.
    '';
    cabal = {
      dependencies = [
        config.packages.atelier-path.dep.minor
      ]
      ++ depList [
        "aeson"
        "bytestring"
        "effectful"
        "effectful-core"
        "effectful-plugin"
        "filepath"
        "text"
        "time"
      ];
      inherit (common) default-extensions;
      meta.synopsis = "File system operations using `atelier-path` and `effectful`.";
    };
    library.enable = true;
  };
}

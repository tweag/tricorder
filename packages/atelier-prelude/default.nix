let
  inherit (import ../../nix/dependencies.nix) depList;
  common = import ../../nix/common.nix;
in
{ lib, ... }: {
  packages.atelier-prelude = {
    src = ./.;
    versionFile = "packages/atelier-prelude/version.nix";
    description = ''
      A custom prelude based on relude, adapted for Effectful — part of the
      atelier toolkit.
    '';
    cabal = {
      author = common.author.original;
      inherit (common.bare) ghc-options;
      prelude.enable = lib.mkForce false;
      prelude.package = "base";
      meta = {
        category = "Prelude";
        synopsis = "Custom relude-based prelude with Effectful conventions";
      };
      dependencies = depList [
        "effectful-core"
        "effectful-plugin"
        "relude"
      ];
    };
    library.enable = true;
  };
}

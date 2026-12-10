{ inputs, lib, ... }:
let
  common = import ./package/common.nix;
  versionToCompilerName = v: "ghc${builtins.replaceStrings [ "." ] [ "" ] v}";
  compilerNames = map versionToCompilerName common.ghc-versions;
in
{
  flake = inputs.hix.lib.flake {
    compat = {
      # Build checks for different versions of GHC
      enable = true;
      versions = compilerNames;
    };
    managed = {
      enable = true;
      lower.enable = true;
      forceBounds.base.upper = "4.23";
    };
    cabal = {
      author = lib.mkDefault common.author.new;
      license = "MIT";
      license-file = "LICENSE";
      copyright = "2026 Tweag";
      meta = {
        inherit (common) tested-with;
        homepage = "https://github.com/tweag/tricorder/tree/main/atelier-prelude";
        category = "Atelier";
        maintainer = common.author.new;
        github = "tweag/tricorder";
        extra-doc-files = [
          "CHANGELOG.md"
          "README.md"
        ];
      };
    };
    envs.dev = {
      # ghc.nixpkgs = inputs.nixpkgs;
      hls.enable = true;
      hoogle = true;
      haskellTools =
        ghc:
        builtins.attrValues {
          inherit (ghc)
            fourmolu
            hlint
            tasty-discover
            weeder
            ;
        };
    };
    packages = {
      atelier-prelude =
        let
          src = ../packages/atelier-prelude;
        in
        {
          inherit src;
          versionFile = "packages/atelier-prelude/version.nix";
          cabal = {
            author = common.author.original;
            inherit (common) default-extensions;
            meta = {
              inherit (common) tested-with;
              category = "Prelude";
              synopsis = "Custom relude-based prelude with Effectful conventions";
            };
          };
          library = {
            enable = true;
            dependencies = [
              "base"
              "effectful-core"
              "relude"
            ];
          };
        };
    };
  };
}

{
  inputs,
  lib,
  withSystem,
  ...
}:
let
  common = import ../nix/common.nix;

  # TODO: Find ways to build with GHC 9.14.
  # default-ghc-version = "9.14";
  additional-ghc-versions = [
    "9.6"
    "9.8"
    "9.10"
    "9.12"
  ];
  ghc-versions = additional-ghc-versions;
  versionToCompilerName = v: "ghc${builtins.concatStringsSep "" (lib.flatten (lib.split "\\." v))}";
  compilerNames = map versionToCompilerName ghc-versions;

  # GHC 9.6-9.10 ship `text`, `parsec` and `Cabal` older than `brick` and our constraints need
  # (GHC 9.12 already ships new enough ones). Boot packages that depend on `text` must be
  # replaced together, or Cabal rejects the build for depending on multiple `text` versions.
  oldGhcOverrides = { super, notest, ... }: {
    text = super.text_2_1_4;
    # Its `issue171` test fails in the sandbox.
    parsec = notest super.parsec_3_1_18_0;
    Cabal-syntax = super.Cabal-syntax_3_14_2_0;
    Cabal = super.Cabal_3_14_2_0;
  };
in
{
  perSystem = { self', ... }: {
    packages = {
      tricorder-static = self'.legacyPackages.tricorder.musl;
      tricorder-mcp-static = self'.legacyPackages.tricorder-mcp.musl;
    };
  };
  flake = inputs.hix.lib.flake (
    { config, ... }: {
      imports = map (x: ../packages/${x}) (
        builtins.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ../packages))
      );
      compat = {
        # Build checks for different versions of GHC
        enable = true;
      };
      compiler = "ghc912";
      ghcVersions = compilerNames;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      gen-overrides.enable = true;
      overrides =
        {
          notest,
          jailbreak,
          hackage,
          super,
          ...
        }:
        {
          effectful = super.effectful_2_7_1_0;
          effectful-core = super.effectful-core_2_7_1_2;
          effectful-plugin = super.effectful-plugin_2_2_0_0;
          strict-mutable-base = hackage "2.0.0.0" "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
          # Tests fail for relude-1.2.2.2
          relude = notest;
          # Not in nixpkgs yet.
          brick = hackage "3.1" "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
          # Complains about `containers-0.8`
          config-ini = jailbreak;
          # Required by brick
          sandwich = hackage "0.4.0.0" "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
        };
      envs.dev.buildInputs =
        { pkgs, ... }:
        withSystem pkgs.stdenv.hostPlatform.system (
          { config, ... }: config.pre-commit.devShell.nativeBuildInputs
        );
      envs.ghc96.overrides = oldGhcOverrides;
      envs.ghc98.overrides = oldGhcOverrides;
      envs.ghc910.overrides = oldGhcOverrides;
      managed = {
        enable = false;
        lower.enable = true;
        forceBounds.base.upper = "4.23";
      };
      main = "tricorder";
      cabal = {
        author = lib.mkDefault common.author.new;
        ghc-options = lib.mkDefault common.options.ghc-options;
        license = "MIT";
        license-file = "LICENSE";
        copyright = "©2026 Tweag";
        inherit (common) language;
        prelude = {
          enable = lib.mkDefault true;
          package = lib.mkDefault config.packages.atelier-prelude.dep.minor;
        };
        meta = {
          tested-with = map (v: "GHC == ${v}") ghc-versions;
          homepage = "https://github.com/tweag/tricorder";
          category = "Atelier";
          maintainer = common.author.new;
          github = "tweag/tricorder";
          extra-doc-files = [
            "CHANGELOG.md"
            "README.md"
          ];
          inherit (common.options) when;
        };
      };
      envs.dev = {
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
    }
  );
}

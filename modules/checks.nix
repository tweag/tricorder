{ inputs, ... }: {
  imports = [ inputs.git-hooks.flakeModule ];
  perSystem =
    {
      lib,
      self',
      pkgs,
      ...
    }:
    let
      unusedConstraints = import ../nix/unused-constraints.nix {
        inherit (self'.legacyPackages.project.config) packages;
      };
    in
    {
      pre-commit.settings.hooks = {
        fourmolu = {
          enable = true;
          package = pkgs.fourmolu;
        };
        hlint = {
          enable = true;
          package = pkgs.hlint;
        };
        nixfmt = {
          enable = true;
          package = pkgs.nixfmt;
          excludes = [ "ops/" ];
        };
        gen-cabal = {
          enable = true;
          files = "(\\.l?hs(-boot)?$)|(\\.cabal$)|((^|/)package\\.nix$)|((^|/)nix/package/.*\\.nix$)|((^|/)packages/.*/default.nix$)";
          entry = self'.apps.gen-cabal.program;
          pass_filenames = false;
        };
        # The release workflow's `needs` are derived from the packages'
        # dependencies; fail if the checked-in workflow has drifted.
        gen-release-workflow = {
          enable = true;
          files = "((^|/)packages/.*/default\\.nix$)|((^|/)nix/package/.*\\.nix$)|(release-hackage\\.yml$)|(release-workflow\\.nu$)";
          entry = "${self'.packages.gen-release-workflow}/bin/gen-release-workflow --check";
          pass_filenames = false;
        };
        skill-docs = {
          enable = true;
          files = "((^|/)agent-plugins/tricorder/skills/tricorder-cli/CLI.md$)|(\\.l?hs(-boot)?$)";
          entry = self'.apps.gen-skill-docs.program;
          pass_filenames = false;
        };

        # Validate tagref cross-references (no dangling refs / duplicate tags).
        tagref = {
          enable = true;
          entry = "${pkgs.tagref}/bin/tagref check";
          pass_filenames = false;
        };
      };
      checks = {
        tricorder = self'.packages.tricorder;
        cabal-check =
          pkgs.runCommand "cabal-check"
            {
              packagenames = builtins.concatStringsSep "\n" (
                builtins.attrNames self'.legacyPackages.project.config.packages
              );
              buildInputs = [
                pkgs.cabal-install
                pkgs.writableTmpDirAsHomeHook
              ];
            }
            ''
              for package in $packagenames; do
                echo "Checking $package" >&2
                (cd "${../.}/packages/$package" && cabal check)
              done
              # Ensuring $out is a directory makes this check compatible with
              # symlinkJoin.
              mkdir -p "$out"
              touch "$out/cabal-check-ok"
            '';
        unused-constraints =
          pkgs.runCommand "unused-constraints"
            {
              unused_constraints = lib.concatMapStringsSep "\n" (s: "- ${s}") unusedConstraints;
            }
            ''
              if test -z "$unused_constraints"; then
                mkdir -p "$out"
                echo "ok" > "$out/check"
              else
                echo "There are unused version constraints in ./nix/package/dependencies.nix:" >&2
                echo "$unused_constraints" >&2
                exit 1
              fi
            '';
      };
    };
}

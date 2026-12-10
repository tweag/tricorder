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
      staticCheck =
        {
          binaryName,
          binary,
          # Shell snippet to smoke-test the binary after the portability check.
          # Defaults to --version (suitable for CLI tools).  Pass null to skip
          # execution entirely, or override for servers that have no --version.
          runCheck ? ''"${binary}" --version'',
        }:
        let
          portabilityCheck =
            if pkgs.stdenv.hostPlatform.isLinux then
              ''
                if ! file "${binary}" | grep -q "statically linked"; then
                  echo "ERROR: ${binaryName} is not statically linked:" >&2
                  file "${binary}" >&2
                  exit 1
                fi
              ''
            else
              ''
                nix_deps=$(otool -L "${binary}" | tail -n +2 | grep '/nix/store' || true)
                if [ -n "$nix_deps" ]; then
                  echo "ERROR: ${binaryName} has /nix/store runtime dependencies:" >&2
                  echo "$nix_deps" >&2
                  exit 1
                fi
              '';
        in
        pkgs.runCommand "${binaryName}-portable"
          {
            nativeBuildInputs = [
              pkgs.file
            ]
            ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [ pkgs.darwin.cctools ];
          }
          ''
            ${portabilityCheck}
            ${lib.optionalString (runCheck != null) runCheck}
            mkdir -p "$out"
            echo "ok" > "$out/check"
          '';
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
      }
      // lib.optionalAttrs (!pkgs.stdenv.hostPlatform.isAarch64) {
        tricorder-static-portable = staticCheck {
          binaryName = "tricorder-static";
          binary = "${self'.packages.tricorder-static}/bin/tricorder";
        };
        tricorder-daemon-static-portable = staticCheck {
          binaryName = "tricorder-daemon-static";
          binary = "${self'.packages.tricorder-static}/bin/tricorder-daemon";
        };
        tricorder-mcp-static-portable = staticCheck {
          binaryName = "tricorder-mcp-static";
          binary = "${self'.packages.tricorder-mcp-static}/bin/tricorder-mcp";
          # tricorder-mcp is an MCP server with no --version flag; feed it a
          # closed stdin (its normal shutdown trigger) and suppress the
          # "stdin closed - shutting down" log so CI output stays clean.
          runCheck = ''"${self'.packages.tricorder-mcp-static}/bin/tricorder-mcp" </dev/null 2>/dev/null'';
        };
      };
    };
}

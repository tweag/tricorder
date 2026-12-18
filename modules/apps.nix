{ inputs, ... }: {
  imports = [ inputs.flake-root.flakeModule ];
  perSystem =
    {
      self',
      system,
      config,
      pkgs,
      lib,
      ...
    }:
    {
      apps = {
        # Weeder: detects unused code
        weeder = {
          type = "app";
          program = "${pkgs.writeShellScript "weeder-app" ''
            echo "Building project with HIE files..."
            ${pkgs.cabal-install}/bin/cabal build --ghc-options=-fwrite-ide-info
            echo "Running weeder to detect unused code..."
            ${pkgs.haskellPackages.weeder}/bin/weeder
          ''}";
        };

        get-changelog-section = {
          type = "app";
          program = lib.getExe (
            pkgs.writeShellApplication {
              name = "get-changelog-section";
              runtimeInputs = [ pkgs.gawk ];
              text = ''
                version="''${1:?Usage: $0 <version> [changelog-file]}"
                changelog="''${2:-tricorder/CHANGELOG.md}"
                version="''${version#v}"

                if [[ ! -f "$changelog" ]]; then
                  echo "error: missing changelog file: $changelog" >&2
                  exit 1
                fi

                section=$(awk -v ver="$version" '
                  /^## \[/ {
                    if (in_section) exit
                    if ($0 ~ "^## \\[" ver "\\]") { in_section = 1; print; next }
                  }
                  in_section { print }
                ' "$changelog")

                if [[ -z "$section" ]]; then
                  echo "error: version $version not found in $changelog" >&2
                  exit 1
                fi
                printf '%s\n' "$section"
              '';
            }
          );
        };

        gen-skill-docs = {
          type = "app";
          program = lib.getExe (
            inputs.flaketilities.lib.${system}.writeNushellApplication {
              name = "gen-skill-docs";
              runtimeInputs = [ pkgs.diffutils ];
              text = /* nu */ ''
                # Generate agent SKILL.md document describing the various
                # commands of Tricorder
                def main [ 
                  --check # Check if current document is up-to-date instead of writing it
                ]: nothing -> nothing {
                  let root = ${lib.getExe config.flake-root.package}
                  let dest = $"($root)/agent-plugins/tricorder/skills/tricorder-cli/CLI.md"
                  let new = '${self'.packages.skill-docs}'
                  if $check {
                    diff $dest $new
                  } else {
                    cp $new $dest
                  }
                }
              '';
            }
          );
        };
      };
    };
}

{
  writeText,
  writeShellScriptBin,
  nix,
  nushell,
}:
let
  script = writeText "release-workflow.nu" /* nu */ ''
    if (which nix-instantiate | length) <= 0 {
      $env.PATH = $env.PATH | prepend '${nix}/bin'
    }

    ${builtins.readFile ./release-workflow.nu}
  '';
in
writeShellScriptBin "gen-release-workflow" ''
  ${nushell}/bin/nu --no-history --no-config-file ${script} "$@"
''

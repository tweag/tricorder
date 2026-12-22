{
  perSystem =
    { self', pkgs, ... }:
    let
      graph = import ./_release-graph.nix {
        inherit (self'.legacyPackages.project.config) packages;
      };
      graphFile = pkgs.writeText "release-graph.json" (builtins.toJSON graph);
      script = pkgs.writeText "release-workflow.nu" /* nu */ ''
        $env.GRAPH_FILE = "${graphFile}"

        ${builtins.readFile ./release-workflow.nu}
      '';
    in
    {
      packages.gen-release-workflow = pkgs.writeShellScriptBin "gen-release-workflow" ''
        ${pkgs.nushell}/bin/nu --no-history --no-config-file ${script} "$@"
      '';
    };
}

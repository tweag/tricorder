{ inputs, ... }:
{
  imports = [
    inputs.flake-root.flakeModule
    ./apps.nix
    ./checks.nix
    ./hix.nix
  ];
  perSystem =
    {
      self',
      lib,
      pkgs,
      ...
    }:
    {
      packages = {
        gen-release-workflow = pkgs.callPackage ./package/gen-release-workflow.nix { };
        skill-docs = pkgs.runCommand "skill-docs" { LANG = "C.UTF-8"; } ''
          '${lib.getExe self'.packages."tricorder:exe:help"}' >"$out"
        '';
      };
    };
}

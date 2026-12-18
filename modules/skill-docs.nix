{
  perSystem = { self', pkgs, ... }: {
    packages = {
      skill-docs = pkgs.runCommand "skill-docs" { LANG = "C.UTF-8"; } ''
        '${self'.packages.tricorder}/bin/tricorder-help' >"$out"
      '';
    };
  };
}

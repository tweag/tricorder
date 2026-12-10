{
  perSystem =
    {
      self',
      lib,
      pkgs,
      ...
    }:
    {
      packages = lib.mkIf (!pkgs.stdenv.hostPlatform.isAarch64) {
        tricorder-static = self'.legacyPackages.tricorder.musl;
        tricorder-mcp-static = self'.legacyPackages.tricorder-mcp.musl;
      };
    };
}

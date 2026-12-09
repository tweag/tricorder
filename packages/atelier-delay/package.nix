let
  inherit (import ../../nix/package/dependencies.nix) depList;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-delay";
  version = "0.0.0.0";
  synopsis = "Effectful Delay effect using time-units";
  description = "`threadDelay`-like effect for using `time-units` types when waiting with `effectful`.";
  github = "tweag/tricorder";
  category = "Atelier";

  extra-doc-files = [
    "CHANGELOG.md"
    "README.md"
  ];

  author = common.author.new;

  inherit (common)
    maintainer
    license
    license-file
    language
    tested-with
    ;

  inherit (common.options) when;
  ghc-options = common.options.warnings;

  dependencies = depList [
    "base"
    "effectful"
    "effectful-core"
    "time-units"
  ];

  library.source-dirs = "src";
}

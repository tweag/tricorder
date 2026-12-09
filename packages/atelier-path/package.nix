let
  inherit (import ../../nix/package/dependencies.nix) depList constraints;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-path";
  version = "0.1.0.0";
  synopsis = "Typed, distinct paths for disambiguating between absolute and relative paths, for use with Effectful";
  description = "Stricter types over FilePath to better distinguish between absolute and relative paths for the situations that need it, for use with the Effectful effect system.";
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
    default-extensions
    tested-with
    ;

  inherit (common.options)
    ghc-options
    when
    ;

  dependencies = [
    {
      name = "base";
      version = constraints.base;
      mixin = [ "hiding (Prelude)" ];
    }
  ]
  ++ depList [
    "aeson"
    "atelier-prelude"
    "effectful"
    "effectful-core"
    "effectful-plugin"
    "filepath"
  ];

  library.source-dirs = "src";
}

let
  inherit (import ../../nix/package/dependencies.nix) depList constraints;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-filesystem";
  version = "1.2.0.0";
  synopsis = "File system operations using `atelier-path` and `effectful`.";
  description = "File system operations from `Effectful.FileSystem` converted to use `atelier-path`'s paths.";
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
    "atelier-path"
    "atelier-prelude"
    "bytestring"
    "effectful"
    "effectful-core"
    "effectful-plugin"
    "filepath"
    "text"
    "time"
  ];

  library.source-dirs = "src";
}

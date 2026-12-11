let
  inherit (import ../../nix/package/dependencies.nix) depList baseWithoutPrelude;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-glob";
  version = "0.0.0.0";
  synopsis = "Glob for Effectful";
  description = "Glob package lifted for use with effectful and atelier-path";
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
    baseWithoutPrelude
  ]
  ++ depList [
    "Glob"
    "atelier-path"
    "atelier-prelude"
    "effectful"
    "effectful-core"
    "effectful-plugin"
    "effectful-th"
  ];

  library.source-dirs = "src";

  tests.atelier-glob-test = {
    main = "Main.hs";
    source-dirs = "test";
    ghc-options = [ "-Wno-prepositive-qualified-module" ];
    build-tools = [ "tasty-discover:tasty-discover" ];
    dependencies = [
      "atelier-glob"
    ]
    ++ depList [
      "Glob"
      "atelier-path"
      "directory"
      "effectful"
      "effectful-core"
      "filepath"
      "tasty"
      "tasty-hunit"
    ];
  };
}

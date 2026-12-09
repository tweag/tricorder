let
  inherit (import ../../nix/package/dependencies.nix) depList baseWithoutPrelude;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-fsnotify";
  version = "0.0.0.0";
  synopsis = "fsnotify in Effectful";
  description = "`fsnotify` lifted for use with `effectful`.";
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
    "atelier-path"
    "atelier-prelude"
    "effectful-core"
    "effectful-plugin"
    "fsnotify"
    "time"
  ];

  library.source-dirs = "src";

  tests.atelier-fsnotify-test = {
    main = "Main.hs";
    source-dirs = "test";
    ghc-options = [ "-Wno-prepositive-qualified-module" ];
    build-tools = [ "tasty-discover:tasty-discover" ];
    dependencies = [
      baseWithoutPrelude
      "atelier-fsnotify"
    ]
    ++ depList [
      "containers"
      "directory"
      "filepath"
      "tasty"
      "tasty-discover"
      "tasty-hunit"
      "time"
    ];
  };
}

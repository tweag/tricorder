let
  inherit (import ../../nix/package/dependencies.nix) depList baseWithoutPrelude;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-daemons";
  version = "0.0.0.0";
  synopsis = "Daemons for Effectful programs";
  description = "Effects and utilities for running and managing daemons in programs using Effectful.";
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

  inherit (common.options)
    ghc-options
    when
    ;

  dependencies = [
    baseWithoutPrelude
  ]
  ++ depList [
    "atelier-prelude"
    "atelier-filesystem"
    "atelier-path"
    "effectful"
    "effectful-core"
    "effectful-plugin"
    "effectful-th"
    "process"
    "typed-process"
  ];

  library = {
    source-dirs = "src";
    other-modules = [ "Atelier.Daemons.KillProcess" ];
    when = [
      {
        condition = "!os(windows)";
        source-dirs = "unix";
        dependencies = depList [ "unix" ];
      }
      {
        condition = "os(windows)";
        source-dirs = "windows";
        dependencies = depList [ "Win32" ];
      }
    ];
  };

  tests.atelier-daemons-test = {
    main = "Main.hs";
    source-dirs = "test";
    inherit (common) default-extensions;
    ghc-options = [ "-Wno-prepositive-qualified-module" ];
    build-tools = [ "tasty-discover:tasty-discover" ];
    dependencies = [
      baseWithoutPrelude
      "atelier-daemons"
    ]
    ++ depList [
      "atelier-path"
      "atelier-prelude"
      "directory"
      "effectful"
      "effectful-core"
      "effectful-plugin"
      "filepath"
      "process"
      "tasty"
      "tasty-discover"
      "tasty-hunit"
    ];
  };
}

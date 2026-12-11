let
  inherit (import ../../nix/package/dependencies.nix) depList;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-clock";
  version = "0.0.0.0";
  synopsis = "Dead-simple Clock effect for effectful programs";
  description = "Mockable Clock effect for querying the current time in effectful programs.";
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

  dependencies = depList [
    "base"
    "effectful-core"
    "effectful-plugin"
    "effectful-th"
    "time"
  ];

  library.source-dirs = "src";

  tests.atelier-clock-test = {
    main = "Main.hs";
    source-dirs = "test";
    ghc-options = [ "-Wno-prepositive-qualified-module" ];
    build-tools = [ "tasty-discover:tasty-discover" ];
    dependencies = [
      "atelier-clock"
    ]
    ++ depList [
      "base"
      "effectful-core"
      "tasty"
      "tasty-hunit"
      "time"
    ];
  };
}

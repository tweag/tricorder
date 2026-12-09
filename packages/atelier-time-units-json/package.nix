let
  inherit (import ../../nix/package/dependencies.nix) depList;
  common = import ../../nix/package/common.nix;
in
{
  name = "atelier-time-units-json";
  version = "0.0.0.0";
  synopsis = "Newtypes for ease of deriving JSON instances for time-units types.";
  description = "Utilities, types and functions for converting between and describing time.";
  github = "tweag/tricorder";
  category = "Data";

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
    when
    ;
  ghc-options = common.options.warnings;

  dependencies = depList [
    "base"
    "aeson"
    "time-units"
  ];

  library.source-dirs = "src";

  tests = {
    atelier-test = {
      main = "Driver.hs";
      source-dirs = "test";
      ghc-options = [ "-Wno-prepositive-qualified-module" ];
      build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = [
        "atelier-time-units-json"
      ]
      ++ depList [
        "tasty"
        "tasty-hunit"
      ];
    };
  };
}

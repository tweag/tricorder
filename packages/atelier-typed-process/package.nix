let
  inherit (import ../../nix/package/dependencies.nix) depList;
  common = import ../../nix/package/common.nix;
  version = "0.2.13.0";
  typed-process-constraints =
    let
      inherit (builtins)
        head
        concatStringsSep
        fromJSON
        splitVersion
        tail
        ;
      take = n: xs: if n <= 0 || xs == [ ] then [ ] else [ (head xs) ] ++ take (n - 1) (tail xs);
      drop = n: xs: if n <= 0 || xs == [ ] then xs else drop (n - 1) (tail xs);
      lowerBound = concatStringsSep "." (take 2 (splitVersion version));
      upperBound = concatStringsSep "." (
        (
          vs:
          let
            majorMajor = take 2 vs;
            minor = head (drop 2 vs);
            nextMinor = toString ((fromJSON minor) + 1);
          in
          majorMajor ++ [ nextMinor ]
        )
          (splitVersion version)
      );
    in
    ">= ${lowerBound} && < ${upperBound}";
in
{
  name = "atelier-typed-process";
  version = "0.2.13.0";
  synopsis = "typed-process lifted for use with effectful";
  description = "Lifted functions from `typed-process` to use with the `effectful` effect system.";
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

  dependencies =
    depList [
      "effectful-core"
      "effectful-plugin"
      "base"
      "effectful"
      "bytestring"
    ]
    ++ [
      "typed-process ${typed-process-constraints}"
    ];

  library.source-dirs = "src";

  tests = {
    atelier-test = {
      main = "Main.hs";
      source-dirs = "test";
      ghc-options = [ "-Wno-prepositive-qualified-module" ];
      build-tools = [ "tasty-discover:tasty-discover" ];
      dependencies = [
        "atelier-typed-process"
      ]
      ++ depList [
        "tasty"
        "tasty-hunit"
      ];
    };
  };
}

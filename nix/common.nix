let
  # Missed-specialisation warnings fire on imported overloaded functions (e.g.
  # realToFrac, Data.Fixed instances, prometheus exporters) that we can't
  # annotate with INLINABLE. They only appear under optimization and aren't
  # actionable.
  warnings = [
    "-Weverything"
    "-Wno-unsafe"
    "-Wno-missing-safe-haskell-mode"
    "-Wno-monomorphism-restriction"
    "-Wno-missing-kind-signatures"
    "-Wno-missing-local-signatures"
    "-Wno-missing-import-lists"
    "-Wno-implicit-prelude"
    "-Wno-unticked-promoted-constructors"
    "-Wno-unused-packages"
    "-Wno-all-missed-specialisations"
    "-Wno-missed-specialisations"
  ];

  bare.ghc-options = warnings;
  with-effectful.ghc-options = warnings ++ [ "-fplugin=Effectful.Plugin" ];

  options = {
    inherit warnings;
    ghc-options = warnings ++ [
      "-fplugin=Effectful.Plugin"
    ];
    when = [
      {
        condition = "impl(GHC >= 9.8)";
        ghc-options = [
          "-Wno-missing-poly-kind-signatures"
          "-Wno-missing-role-annotations"
        ];
      }
    ];
  };
in
{
  author.original = "Christian Georgii";
  author.new = "Victor Nascimento Bakke <victor.bakke@tweag.io>";
  maintainer = "Victor Nascimento Bakke <victor.bakke@tweag.io>";
  license = "MIT";
  license-file = "LICENSE";
  language = "GHC2021";

  inherit
    bare
    with-effectful
    ;

  inherit options;
  test-suite = {
    with-effectful.ghc-options = options.ghc-options ++ [
      "-Wno-prepositive-qualified-module"
    ];
    bare.ghc-options = options.warnings ++ [
      "-Wno-prepositive-qualified-module"
    ];
  };

  default-extensions = [
    "BlockArguments"
    "DataKinds"
    "DeriveAnyClass"
    "DerivingStrategies"
    "DerivingVia"
    "DuplicateRecordFields"
    "FlexibleContexts"
    "GADTs"
    "LambdaCase"
    "MultiWayIf"
    "OverloadedLabels"
    "OverloadedRecordDot"
    "OverloadedStrings"
    "StrictData"
    "TemplateHaskell"
    "TypeFamilies"
  ];
}

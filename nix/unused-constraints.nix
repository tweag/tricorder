# Given the evaluated hix `config.packages` (as found at
# `legacyPackages.<system>.project.config.packages`), returns the names of
# entries in `constraints` that no package component depends on.
{ packages }:
let
  inherit (import ./dependencies.nix) constraints;

  # Recursively walk a component's config and collect every dependency that
  # resolves to a `constraints` entry. Dependencies appear either as
  # `{ name = ...; version = ...; }` records (from `depList`) or as raw strings
  # such as `"Win32 >=2.14 && <2.15"`; matching both covers every field that
  # holds dependencies (including those nested in `when` blocks).
  collectNames =
    value:
    if builtins.isAttrs value then
      (
        if
          builtins.hasAttr "name" value
          && builtins.isString value.name
          && builtins.hasAttr value.name constraints
        then
          [ value.name ]
        else
          [ ]
      )
      ++ builtins.concatMap collectNames (builtins.attrValues value)
    else if builtins.isList value then
      builtins.concatMap collectNames value
    else if builtins.isString value then
      let
        first = builtins.head (builtins.match "([^ ]*).*" value);
      in
      if builtins.hasAttr first constraints then [ first ] else [ ]
    else
      [ ];

  # Only the cabal component configs; the other package attributes hold
  # derivations and metadata that are irrelevant (and expensive) to walk.
  componentNames = [
    "cabal"
    "library"
    "libraries"
    "executable"
    "executables"
    "test"
    "tests"
    "benchmark"
    "benchmarks"
  ];

  usedNames = builtins.concatMap (
    package: builtins.concatMap (c: collectNames (package.${c} or { })) componentNames
  ) (builtins.attrValues packages);

  usedSet = builtins.listToAttrs (
    map (n: {
      name = n;
      value = true;
    }) usedNames
  );

  # `base` is supplied by hix itself (`managed.forceBounds.base`, the prelude
  # mixin), not by any package's own dependency lists.
  implicitNames = [ "base" ];
in
builtins.filter (n: !(builtins.hasAttr n usedSet) && !(builtins.elem n implicitNames)) (
  builtins.attrNames constraints
)

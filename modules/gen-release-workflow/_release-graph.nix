# Given the evaluated hix `config.packages` (as found at
# `legacyPackages.<system>.project.config.packages`), returns an attrset
# mapping each package name to the sorted names of the sibling packages it
# depends on. Library, internal libraries and executables count; test suites
# and benchmarks are ignored, since they do not constrain release order.
{ packages }:
let
  dependencyNames =
    component:
    let
      explicit = builtins.filter (d: builtins.isAttrs d && (d.local or false)) (
        component.dependencies or [ ]
      );
      # The custom prelude is a (mixin) dependency that is not listed in
      # `dependencies`.
      prelude = component.prelude or { };
      implicit = if prelude.enable or false then [ prelude.package ] else [ ];
    in
    map (d: d.name) (explicit ++ implicit);

  attrValuesOr = set: builtins.attrValues set;

  siblingDeps =
    name: package:
    let
      components = [
        package.cabal
      ]
      ++ (if package.library.enable or false then [ package.library ] else [ ])
      ++ attrValuesOr (package.libraries or { })
      ++ attrValuesOr (package.executables or { });
      names = builtins.concatMap dependencyNames components;
    in
    builtins.sort builtins.lessThan (
      builtins.attrNames (
        builtins.listToAttrs (
          map (n: {
            name = n;
            value = null;
          }) (builtins.filter (n: n != name) names)
        )
      )
    );
in
builtins.mapAttrs siblingDeps packages

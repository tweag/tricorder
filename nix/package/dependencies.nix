let
  dep = name: {
    inherit name;
    version = constraints.${name};
  };
  inherit (import ./common.nix) packageNames;
  inherit (builtins)
    splitVersion
    listToAttrs
    length
    genList
    elemAt
    concatStringsSep
    ;
  take =
    count: list:
    let
      len = length list;
    in
    genList (elemAt list) (if count > len then len else count);
  packageVersions = listToAttrs (
    map (name: {
      inherit name;
      value =
        let
          inherit (import ../../packages/${name}/package.nix) version;
        in
        "^>=${concatStringsSep "." (take 2 (splitVersion version))}";
    }) packageNames
  );
  baseWithoutPrelude = {
    name = "base";
    version = constraints.base;
    mixin = [ "hiding (Prelude)" ];
  };

  depList = map dep;
  constraints = packageVersions // {
    Cabal = ">=3.12 && <3.17";
    Cabal-syntax = ">=3.12 && <3.17";
    Glob = ">=0.10 && <0.11";
    Win32 = ">=2.14 && <2.15";
    aeson = ">=2.2 && <2.4";
    autodocodec = ">=0.6 && <0.8";
    autodocodec-schema = ">=0.2 && <0.3";
    base = ">=4.18 && < 4.23";
    base64-bytestring = ">=1.2 && <1.3";
    brick = ">=3.1 && <3.2";
    bytestring = ">=0.11 && <0.13";
    casing = ">=0.1 && <0.2";
    containers = ">=0.6 && <0.9";
    daemons = ">=0.4 && <0.5";
    data-default = ">=0.8 && <0.9";
    directory = ">=1.3 && <1.4";
    effectful = ">=2.7 && <2.8";
    effectful-core = ">=2.7 && <2.8";
    effectful-plugin = ">=2.2 && <2.3";
    effectful-th = ">=1.0 && <1.1";
    filepath = ">=1.4 && <1.6";
    fsnotify = ">=0.4 && <0.5";
    hashable = ">=1.5 && <1.6";
    hedgehog = ">=1.7 && <1.8";
    http-api-data = ">=0.5.1 && <0.8";
    http-types = ">=0.12 && <0.13";
    ki = ">=1.0 && <1.1";
    list-t = ">=1.0 && <1.1";
    mcp-server = ">=0.2 && <0.3";
    megaparsec = ">=9.7 && <9.9";
    mtl = ">=2.3 && <2.4";
    network = ">=3.2 && <3.3";
    optparse-applicative = ">=0.19 && <0.20";
    process = ">=1.6 && <1.7";
    prometheus-client = ">=1.1 && <1.2";
    prometheus-metrics-ghc = ">=1.0 && <1.1";
    regex-tdfa = ">=1.3.2.5 && <1.4";
    relude = ">=1.2 && <1.3";
    req = ">=3.13.4 && <3.14";
    stm = ">=2.5 && <2.6";
    stm-containers = ">=1.2 && <1.3";
    tar = ">=0.6 && <0.8";
    tasty = ">=1.5 && <1.6";
    tasty-discover = ">=5.2 && <5.3";
    tasty-hedgehog = ">=1.4 && <1.5";
    tasty-hunit = ">=0.10.2 && < 0.11";
    template-haskell = ">=2.20 && <2.25";
    text = ">=2.1 && <2.2";
    time = ">=1.12 && <1.17";
    time-units = ">=1.0 && <1.1";
    typed-process = ">=0.2 && <0.3";
    unagi-chan = ">=0.4 && <0.5";
    unix = ">=2.8 && <2.9";
    unordered-containers = ">=0.2 && <0.3";
    uuid = ">=1.3 && <1.4";
    vty = ">=6.5 && <6.8";
    vty-crossplatform = ">=0.5 && <0.6";
    wai = ">=3.2 && <3.3";
    warp = ">=3.4 && <3.5";
    yaml = ">=0.11 && <0.12";
    zlib = ">=0.7 && <0.8";
  };
in
{
  inherit
    constraints
    dep
    depList
    baseWithoutPrelude
    ;
}

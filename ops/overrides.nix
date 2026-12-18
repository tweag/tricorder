{
  dev = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  ghc910-extends-ghc910 = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  ghc912-extends-ghc912 = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  ghc96-extends-ghc96 = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  ghc98-extends-ghc98 = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  min = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
  profiled = {
    brick = {
  meta = {
    sha256 = "sha256-6WNGwSei8NGoa/cI1rXqSfC9P/hf/JjsiJG5TMEWwhQ=";
    ver = "3.1";
  };
  drv = { mkDerivation, base, bimap, bytestring, config-ini, containers
, data-clist, deepseq, directory, exceptions, filepath, hashable
, lib, microlens, microlens-mtl, microlens-platform, microlens-th
, mtl, QuickCheck, stm, template-haskell, text, text-zipper, time
, unix-compat, unordered-containers, vector, vty, vty-crossplatform
, word-wrap
}:
mkDerivation {
  pname = "brick";
  version = "3.1";
  src = /nix/store/lrn8vcxv8hwjigpppzxipdih3s1rq8ss-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    base bimap bytestring config-ini containers data-clist deepseq
    directory exceptions filepath hashable microlens microlens-mtl
    microlens-platform microlens-th mtl stm template-haskell text
    text-zipper time unix-compat unordered-containers vector vty
    vty-crossplatform word-wrap
  ];
  testHaskellDepends = [
    base containers microlens QuickCheck vector vty vty-crossplatform
  ];
  homepage = "https://github.com/jtdaugherty/brick/";
  description = "A declarative terminal user interface library";
  license = lib.licenses.bsd3;
}
;
}
;
    sandwich = {
  meta = {
    sha256 = "sha256-osXcHPkZg0FYpgu/6kynkHvy6Uu8zLK4q7HXu+rVUUI=";
    ver = "0.4.0.0";
  };
  drv = { mkDerivation, aeson, ansi-terminal, async, base, brick
, bytestring, colour, containers, deepseq, directory, exceptions
, filepath, free, lib, microlens, microlens-th, monad-control
, monad-logger, mtl, network, optparse-applicative, pretty-show
, process, retry, safe, stm, string-interpolate, template-haskell
, text, time, transformers, transformers-base, unix, unliftio
, unliftio-core, vector, vty, vty-crossplatform
}:
mkDerivation {
  pname = "sandwich";
  version = "0.4.0.0";
  src = /nix/store/xf7ykqlhqwnr4yrl45ayp1k6s99d6zhf-source;
  isLibrary = true;
  isExecutable = true;
  libraryHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  executableHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  testHaskellDepends = [
    aeson ansi-terminal async base brick bytestring colour containers
    deepseq directory exceptions filepath free microlens microlens-th
    monad-control monad-logger mtl network optparse-applicative
    pretty-show process retry safe stm string-interpolate
    template-haskell text time transformers transformers-base unix
    unliftio unliftio-core vector vty vty-crossplatform
  ];
  homepage = "https://codedownio.github.io/sandwich";
  description = "Yet another test framework for Haskell";
  license = lib.licenses.bsd3;
}
;
}
;
    strict-mutable-base = {
  meta = {
    sha256 = "sha256-3o2PMN8l56X7ULqyNNJrJQZ8xgqqOsxhjm0jfULQt+k=";
    ver = "2.0.0.0";
  };
  drv = { mkDerivation, base, deepseq, lib, tasty, tasty-hunit }:
mkDerivation {
  pname = "strict-mutable-base";
  version = "2.0.0.0";
  src = /nix/store/mwba8i3ahwsh6f0msxxrkqzs397n0m2v-source;
  libraryHaskellDepends = [ base deepseq ];
  testHaskellDepends = [ base tasty tasty-hunit ];
  homepage = "https://github.com/arybczak/strict-mutable";
  description = "Strict variants of mutable data types from base";
  license = lib.meta.getLicenseFromSpdxId "BSD-3-Clause";
}
;
}
;
  };
}
# atelier-typed-process

[`typed-process`] lifted to use [the `Eff` monad] from [`effectful`].

## Overview

`atelier-typed-process` wraps `IO` functions from `typed-process` and lifts
them into the `Eff` monad, for use with the `effectful` effect system, as
operations on [the `Process` effect].

## License

MIT — see [LICENSE](LICENSE).

[the `Process` effect]: https://hackage-content.haskell.org/package/effectful-2.7.1.0/docs/Effectful-Process.html#t:Process
[`typed-process`]: https://hackage.haskell.org/package/typed-process
[the `Eff` monad]: https://hackage-content.haskell.org/package/effectful-core-2.7.1.2/docs/Effectful.html#g:8
[`effectful`]: https://hackage-content.haskell.org/package/effectful-2.7.1.0

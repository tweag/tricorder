FROM glcr.b-data.ch/ghc/ghc-musl:9.12.2 as platform
MAINTAINER Victor victor.bakke@tweag.io
WORKDIR /src
RUN cabal update
COPY ./packages packages
COPY ./cabal.project cabal.project

FROM platform AS tricorder-static
RUN cabal build tricorder:exe:tricorder \
  --only-dependencies \
  --enable-optimization=2
RUN cabal install tricorder:exe:tricorder \
  --enable-executable-static \
  --disable-executable-dynamic \
  --enable-optimization=2 \
  --enable-executable-stripping \
  --installdir=/out

FROM platform AS tricorder-mcp-static
RUN cabal build tricorder-mcp:exe:tricorder-mcp \
  --only-dependencies \
  --enable-optimization=2
RUN cabal install tricorder-mcp:exe:tricorder-mcp \
  --enable-executable-static \
  --disable-executable-dynamic \
  --enable-optimization=2 \
  --enable-executable-stripping \
  --installdir=/out

FROM tricorder-static AS main

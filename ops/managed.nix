{
  bounds = {
    atelier-prelude = {
      base = {
        lower = "4.19.2.0";
        upper = "4.23";
      };
      effectful-core = {
        lower = "1.0.0.0";
        upper = "2.8";
      };
      relude = {
        lower = "1.2.1.0";
        upper = "1.3";
      };
    };
  };
  versions = {
    latest = {
      base = "4.21.3.0";
      effectful-core = "2.7.1.2";
      relude = "1.2.2.2";
    };
    lower = {
      base = "4.19.2.0";
      effectful-core = "1.0.0.0";
      relude = "1.2.1.0";
    };
  };
  initial = {
    latest = {};
    lower = {
      effectful-core = "2.7.0.0";
      relude = "1.2.1.0";
    };
  };
  overrides = {
    latest = {
      effectful-core = {
        version = "2.7.1.2";
        hash = "1kswfv5cz9rz1fs2j10w7fgy2pdwq84h257a2wb17p0q8n9ld61r";
        repo = "hackage.haskell.org";
      };
      strict-mutable-base = {
        version = "2.0.0.0";
        hash = "1sdps117s8vdirhwqfma1b37q1i5dg939cmsa3xsbrr5vwq8z3fy";
        repo = "hackage.haskell.org";
      };
    };
    lower = {
      effectful-core = {
        version = "1.0.0.0";
        hash = "06pk6zdjaai0r32q5smnccvf03rafmclrj685l8hdw5k9sapv33k";
        repo = "hackage.haskell.org";
      };
      relude = {
        version = "1.2.1.0";
        hash = "0scfivrq6p3hlqkj49kh9m9l8nkwbq339bcpc4rrsd0fq9b8ripc";
        repo = "hackage.haskell.org";
      };
      unordered-containers = {
        version = "0.2.21.1";
        hash = "0778vm0632ddgi74096a4lcf5di0ra2wq2xafifrd9c2s07wgbj5";
        repo = "hackage.haskell.org";
      };
    };
  };
  solver = {
    latest = {};
    lower = {};
  };
  packages = {};
  resolving = false;
}

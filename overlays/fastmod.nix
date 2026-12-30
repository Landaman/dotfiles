final: prev: {
  # The 0.4.4 tests cannot find the binary with newer Cargo build directories
  # https://github.com/NixOS/nixpkgs/issues/607171
  fastmod = prev.fastmod.overrideAttrs { doCheck = false; };
}

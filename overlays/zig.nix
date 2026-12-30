_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  # Herdr needs Zig, whose generated C trips an error added in Clang 23
  # https://github.com/NixOS/nixpkgs/pull/608337
  zig_0_16 = prev.zig_0_16.overrideAttrs (old: {
    cmakeFlags = old.cmakeFlags ++ [
      (prev.lib.cmakeFeature "CMAKE_C_FLAGS" "-Wno-error=incompatible-pointer-types")
    ];
  });
}

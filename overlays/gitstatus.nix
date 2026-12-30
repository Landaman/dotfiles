_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  # The bundled libgit2 fork trips an error added in newer versions of Clang
  # https://github.com/NixOS/nixpkgs/pull/609150
  gitstatus = prev.gitstatus.overrideAttrs (old: {
    buildInputs = map (
      input:
      if input.pname or "" == "romkatv_libgit2" then
        input.overrideAttrs (libgit2: {
          env = (libgit2.env or { }) // {
            NIX_CFLAGS_COMPILE = toString [
              (libgit2.env.NIX_CFLAGS_COMPILE or "")
              "-Wno-error=incompatible-pointer-types"
            ];
          };
        })
      else
        input
    ) old.buildInputs;
  });
}

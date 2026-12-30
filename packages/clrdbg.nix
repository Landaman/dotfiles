{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  makeWrapper,
  autoPatchelfHook,
  stdenv,
  icu,
  openssl,
  zlib,
  lttng-ust_2_12,
}:
let
  sources = {
    aarch64-linux = {
      runtime = "linux-arm64";
      hash = "sha256-s7s8lHHQKbT7nDtPEM64/I9oIe8XlOAk41qoyVqo0y4=";
    };
    x86_64-linux = {
      runtime = "linux-x64";
      hash = "sha256-6mBilGAa7ausbayWE6V/OETfFj+LknK1eJfb2KxIdZQ=";
    };
    aarch64-darwin = {
      runtime = "osx-arm64";
      hash = "sha256-CuTbiaAPzVb2LZksHN6bJS/zbwdJgTldsbZs59OzqJY=";
    };
    x86_64-darwin = {
      runtime = "osx-x64";
      hash = "sha256-T+eeIqOFAC9E4+VWxijjItvtSgvNRiFcjV2VwGFaw3Q=";
    };
  };
  source = sources.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation rec {
  pname = "clrdbg";
  version = "18.3.0";
  src = fetchurl {
    url = "https://github.com/JaneySprings/clrdbg/releases/download/${version}/clrdbg_${source.runtime}.zip";
    inherit (source) hash;
  };

  nativeBuildInputs = [
    unzip
    makeWrapper
  ]
  ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenvNoCC.hostPlatform.isLinux [
    (lib.getLib stdenv.cc.cc)
    zlib
    openssl
    icu
    lttng-ust_2_12
  ];
  # CoreCLR loads these libraries dynamically rather than through ELF dependencies.
  runtimeDependencies = lib.optionals stdenvNoCC.hostPlatform.isLinux [
    (lib.getLib openssl)
    (lib.getLib icu)
  ];
  dontUnpack = true;
  installPhase = ''
    runHook preInstall
    mkdir -p $out/lib/clrdbg
    unzip $src -d $out/lib/clrdbg
    chmod +x $out/lib/clrdbg/clrdbg
    makeWrapper $out/lib/clrdbg/clrdbg $out/bin/clrdbg
    runHook postInstall
  '';

  meta = {
    description = ".NET debug adapter used by DotRush";
    homepage = "https://github.com/JaneySprings/clrdbg";
    license = lib.licenses.mit;
    platforms = builtins.attrNames sources;
    mainProgram = "clrdbg";
  };
}

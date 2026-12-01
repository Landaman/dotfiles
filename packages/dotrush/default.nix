{
  lib,
  buildDotnetModule,
  fetchFromGitHub,
  dotnetCorePackages,
}:
let
  sdk = dotnetCorePackages.sdk_10_0;
in
buildDotnetModule (finalAttrs: {
  pname = "dotrush";
  version = "2026.11";
  src = fetchFromGitHub {
    owner = "JaneySprings";
    repo = "DotRush";
    tag = finalAttrs.version;
    hash = "sha256-0D66h9ameyLLetbdm2ugh9652A9+Gagx9YY6QUY2VV4=";
  };

  patches = [ ./writable-cache.patch ];
  projectFile = "src/DotRush.Roslyn.Server/DotRush.Roslyn.Server.csproj";
  nugetDeps = ./deps.json;
  dotnet-sdk = sdk;
  useAppHost = false;
  executables = [ ];

  # Build the server project directly without restoring the Cake tool
  postPatch = ''
    rm .config/dotnet-tools.json
  '';

  postInstall = ''
    makeWrapper ${sdk}/bin/dotnet "$out/bin/dotrush" \
      --set DOTNET_ROOT ${sdk}/share/dotnet \
      --add-flags "$out/lib/dotrush/DotRush.dll"
  '';

  meta = {
    description = "DotRush C# language server";
    homepage = "https://github.com/JaneySprings/DotRush";
    license = lib.licenses.mit;
    platforms = lib.platforms.unix;
    mainProgram = "dotrush";
  };
})

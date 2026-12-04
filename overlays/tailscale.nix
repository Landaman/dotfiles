final: prev:
let
  version = "1.106.3";
in
{
  tailscale = prev.tailscale.overrideAttrs (old: {
    inherit version;
    src = old.src.overrideAttrs (_: {
      outputHash = "sha256-xdNOzdp+ZI4y2zL4nYnvccFxq/cchQ+S3AG3Qwyf2/w=";
    });
    # The release includes both patches carried by nixpkgs
    patches = [ ];
    vendorHash = "sha256-OtxkMh/cpH2wN0+yThIRCVgtTwzK7rCqDl0LDgrVEYg=";
  });

  tailscale-gui = prev.tailscale-gui.overrideAttrs (old: {
    inherit version;
    src = old.src.overrideAttrs (_: {
      outputHash = "sha256-aydT6UadqGdOUVlKXi0gXMMXADfVe1AajfvyUPDGVBg=";
    });
    nativeBuildInputs = old.nativeBuildInputs ++ [ final.makeWrapper ];

    # The installer payload now contains the entire signed app bundle
    installPhase = ''
      runHook preInstall
      xar -xf "$src"
      cd Distribution.pkg
      pbzx -n Payload | cpio -i

      mkdir -p "$out/Applications" "$out/bin"
      mv Tailscale.app "$out/Applications/"
      # The executable needs its bundle path to identify itself
      makeWrapper "$out/Applications/Tailscale.app/Contents/MacOS/Tailscale" "$out/bin/tailscale"
      ln -s ${final.tailscale}/share "$out/share"

      runHook postInstall
    '';
  });
}

final: prev:
let
  version = "1.106.5";
in
{
  tailscale = prev.tailscale.overrideAttrs (old: {
    inherit version;
    src = old.src.overrideAttrs (_: {
      outputHash = "sha256-A8aF0VnBCGVS4tUPtZhesNIFZhhA/Yy6vyNmVWJBV3I=";
    });
    vendorHash = "sha256-NCb6McDN52eo4QAeLyMTg7U7pNPeX91yy85LGv9sNJA=";
  });

  tailscale-gui = prev.tailscale-gui.overrideAttrs (old: {
    inherit version;
    src = old.src.overrideAttrs (_: {
      outputHash = "sha256-afC8KPFSFbi0i4QGaDxpCYBiTvBOfdZlwVDSzYvX1bo=";
    });
    # Expose the CLI completions alongside the upstream GUI bundle
    postInstall = (old.postInstall or "") + ''
      ln -s ${final.tailscale}/share "$out/share"
    '';
  });
}

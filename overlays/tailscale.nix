final: prev:
let
  version = "1.106.5";
in
{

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

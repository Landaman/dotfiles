final: prev:
let
  version = "1.106.7";
in
{

  tailscale-gui = prev.tailscale-gui.overrideAttrs (old: {
    inherit version;
    src = old.src.overrideAttrs (_: {
      outputHash = "sha256-94D7NE2Whn/qW6iAI3xjJ0hFSxANE6wP6Hhdf+22hZ0=";
    });
    # Expose the CLI completions alongside the upstream GUI bundle
    postInstall = (old.postInstall or "") + ''
      ln -s ${final.tailscale}/share "$out/share"
    '';
  });
}

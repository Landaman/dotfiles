final: prev: {
  claude-desktop = final.callPackage ../packages/claude-desktop.nix {
    # Claude limits secret storage when it picks GNOME Keyring automatically on Hyprland
    commandLineArgs = "--password-store=gnome-libsecret";
  };
}

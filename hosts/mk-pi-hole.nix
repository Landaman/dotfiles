# Helper to make multiple pi systems with the same config
# Inputs: pinned nixpkgs, nixos-hardware, secrets, and overlays
# Returns a host builder accepting systemName, optional specialArgs, and extraModules
{
  nixpkgs,
  nixos-hardware,
  secrets,
  overlays,
}:
(
  {
    systemName,
    specialArgs ? { },
    extraModules ? [ ],
  }:
  nixpkgs.lib.nixosSystem {
    specialArgs = specialArgs // {
      inherit secrets systemName;
      hardware = nixos-hardware;
    };
    modules = [
      ../hardware/pi/hardware-pi02.nix
      ../settings
      ../settings/wifi.nix
      ../apps/utilities/tailscale
      ../apps/services/avahi.nix
      ../apps/services/pi-hole
      {
        headless.enable = true;
        networking.lanInterfaces = [ "wlan0" ];
        # Limit concurrent cache imports to reduce memory and microSD I/O pressure
        nix.settings.max-substitution-jobs = 2;
        nixpkgs.overlays = overlays;
        services.tailscale.autoConnect.enable = true;
      }
    ]
    ++ extraModules;
  }
)

# Build the Fedora home server from pinned nixpkgs, secrets, and shared overlays
{
  nixpkgs,
  lanzaboote,
  secrets,
  overlays,
  home-manager,
  catppuccin,
  flake,
}:
let
  systemSecrets = secrets.fedora-home-server;
  networkSecrets = secrets.networks.${systemSecrets.network};
in
nixpkgs.lib.nixosSystem {
  specialArgs = {
    inherit
      secrets
      nixpkgs
      catppuccin
      flake
      ;
    homeManager = home-manager;
    hostname = "fedora-home-server";
    systemName = "fedora-home-server";
  };
  modules = [
    lanzaboote.nixosModules.lanzaboote
    (
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        nixpkgs.overlays = overlays;
        imports = [
          ./personal-agents.nix
          ../hardware/asus-gl552vw.nix
          ../modules/files.nix
          ../settings
          ../settings/home-manager.nix
          ../apps/ai
          ../apps/shell
          ../apps/tools
          ../apps/editors
          ../apps/lang
          ../apps/window
          ../apps/window/hyprland/tray.nix
          ../apps/desktop/firefox.nix
          ../apps/desktop/chrome.nix
          ../apps/utilities/tailscale
          ../apps/services/avahi.nix
          ../apps/services/gnome-keyring.nix
          ../apps/catppuccin.nix
        ];

        headless.enable = true;

        # Leave headroom for services while deployments build and unpack on the HDD
        nix.settings = {
          max-jobs = 2;
          cores = 2;
          max-substitution-jobs = 2;
        };

        system.stateVersion = "26.05";

        users.users.${config.user.username} = {
          shell = pkgs.bashInteractive;
          # Keep services and rootless containers running after SSH disconnects
          linger = true;
        };

        # Lingering user managers must not load units until Home Manager has linked the current ones
        systemd.services."user@".after = [ "home-manager-${config.user.username}.service" ];

        services.tailscale.autoConnect.enable = true;
        networking = {
          lanInterfaces = [ "enp3s0f1" ];
          useDHCP = false;
          interfaces.enp3s0f1.useDHCP = true;
          # Pin IPv4 through dhcpcd so it keeps handling IPv6 router advertisements
          dhcpcd.extraConfig = ''
            interface enp3s0f1
            static ip_address=${systemSecrets.ipAddress}/${toString networkSecrets.ipPrefixLength}
            static routers=${networkSecrets.defaultGateway}
            static domain_name_servers=${networkSecrets.defaultGateway}
          '';
        };

        home-manager.users.${config.user.username} = {
          catppuccin.autoEnable = false;
          home.stateVersion = "26.05";
          programs.git.settings.user = {
            name = "Ian Wright";
            email = "49083526+Landaman@users.noreply.github.com";
          };
          programs.jujutsu.settings.user.name = "Ian Wright";

          # Weston advertises its first render node to clients even when DRI_PRIME changes its renderer
          systemd.user.services.headless-hyprland-backend.Service = {
            InaccessiblePaths = "-/dev/dri/by-path/pci-0000:01:00.0-render";
            # NVIDIA EGL can still load without its render node and only offers DMA-BUF v3 here
            Environment = [
              "__EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
            ];
          };
        };

        # Closing the lid locks the desktop while the server stays awake
        services.logind.settings.Login = {
          HandleLidSwitch = "lock";
          HandleLidSwitchExternalPower = "lock";
          HandleLidSwitchDocked = "lock";
        };
        systemd.targets = {
          sleep.enable = false;
          suspend.enable = false;
          hibernate.enable = false;
          hybrid-sleep.enable = false;
        };
      }
    )
  ];
}

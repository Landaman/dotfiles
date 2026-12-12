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
      ({ pkgs, ... }: {
        headless.enable = true;
        networking.lanInterfaces = [ "wlan0" ];
        # Limit concurrent cache imports to reduce memory and microSD I/O pressure
        nix.settings.max-substitution-jobs = 2;
        nixpkgs.overlays = overlays;
        services.tailscale.autoConnect.enable = true;
        # Let the recovery service inspect association state through the local control socket
        networking.wireless.extraConfig = "ctrl_interface=/run/wpa_supplicant/control";

        systemd.timers.pi-hole-wifi-recovery = {
          description = "Check Pi-hole Wi-Fi carrier";
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnActiveSec = "30s";
            OnUnitInactiveSec = "30s";
            AccuracySec = "1s";
          };
        };

        systemd.services.pi-hole-wifi-recovery = {
          description = "Recover Pi-hole Wi-Fi after sustained carrier loss";
          path = [ pkgs.wpa_supplicant ];
          serviceConfig = {
            Type = "oneshot";
            RuntimeDirectory = "pi-hole-wifi-recovery";
            RuntimeDirectoryMode = "0700";
            RuntimeDirectoryPreserve = "yes";
          };
          script = ''
            down_since="$RUNTIME_DIRECTORY/down-since"
            last_attempt="$RUNTIME_DIRECTORY/last-attempt"
            supplicant=wpa_supplicant-wlan0.service

            if ! systemctl is-active --quiet "$supplicant" ||
              ! carrier=$(cat /sys/class/net/wlan0/carrier 2>/dev/null); then
              rm -f "$down_since"
              exit 0
            fi

            if [[ $carrier != 0 ]]; then
              if [[ -f $down_since ]]; then
                echo 'wlan0 carrier restored'
                rm -f "$down_since"
              fi
              exit 0
            fi

            # Use uptime so clock synchronization cannot change the recovery thresholds
            read -r uptime _ < /proc/uptime
            now=''${uptime%%.*}
            if [[ ! -f $down_since ]]; then
              echo "$now" > "$down_since"
            fi
            if (( now - $(<"$down_since") < 120 )); then
              exit 0
            fi
            if [[ -f $last_attempt ]] && (( now - $(<"$last_attempt") < 600 )); then
              exit 0
            fi

            control=/run/wpa_supplicant/control
            status=$(timeout 5s wpa_cli -s "$control" -p "$control" -i wlan0 status) || status='Supplicant status unavailable'
            [[ $(cat /sys/class/net/wlan0/carrier 2>/dev/null) == 0 ]] || exit 0
            echo "wlan0 has no carrier ($(( now - $(<"$down_since") ))s); requesting $supplicant restart"
            printf '%s\n' "$status"
            echo "$now" > "$last_attempt"
            if ! systemctl try-restart "$supplicant"; then
              echo "Failed to restart $supplicant" >&2
            fi
          '';
        };
      })
    ]
    ++ extraModules;
  }
)

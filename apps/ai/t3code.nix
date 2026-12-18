{
  pkgs,
  _class,
  config,
  lib,
  homeManager,
  ...
}:
let
  username = config.user.username;
  servePort = 3773;
  backendPort = 3774;
  backendAddress = "127.0.0.1:${toString backendPort}";
in
lib.mkMerge [
  {
    home-manager.users.${username}.home.packages = (
      with pkgs;
      [
        t3code
      ]
    );
  }
  (lib.optionalAttrs (_class == "darwin") {
    home-manager.users.${username}.home.activation.signT3Code =
      import ../../lib/mac-sign-app.nix { inherit pkgs homeManager; } {
        appName = "T3 Code (Beta)";
        keyName = "t3code";
      };
  })
  (lib.optionalAttrs (_class == "nixos") (
    lib.mkIf config.headless.enable {
      services.tailscale.machineServe."${toString servePort}".target =
        "http://${backendAddress}";

      networking.firewall.interfaces = lib.genAttrs config.networking.lanInterfaces (_: {
        allowedTCPPorts = [ servePort ];
      });

      # Share the Tailscale Serve port on the LAN interfaces
      systemd.sockets = lib.listToAttrs (
        map (interface: {
          name = "t3code-lan-${interface}";
          value = {
            wantedBy = [ "sockets.target" ];
            listenStreams = [ "0.0.0.0:${toString servePort}" ];
            socketConfig = {
              BindToDevice = interface;
              Service = "t3code-lan.service";
            };
          };
        }) config.networking.lanInterfaces
      );
      systemd.services.t3code-lan = lib.mkIf (config.networking.lanInterfaces != [ ]) {
        description = "Forward LAN connections to T3 Code";
        serviceConfig = {
          DynamicUser = true;
          ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd ${backendAddress}";
        };
      };

      home-manager.users.${username}.systemd.user.services.t3code = {
        Unit.Description = "T3 Code headless server";
        Service = {
          ExecStart = "${lib.getExe' pkgs.t3code "t3"} serve --host 127.0.0.1 --port ${toString backendPort}";

          # Copied from the T3 Code "t3 up" service
          WorkingDirectory = "%h";
          KillMode = "mixed";
          OOMPolicy = "continue";
          CPUWeight = 1000;
          IOWeight = 1000;
          MemoryLow = "1536M";
          OOMScoreAdjust = 100;
          ManagedOOMPreference = "avoid";
          Restart = "on-failure";
          RestartSec = 5;
        };
        Install.WantedBy = [ "default.target" ];
      };
    }
  ))
]

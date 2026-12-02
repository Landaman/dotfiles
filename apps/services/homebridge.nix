{
  lib,
  config,
  ...
}:
let
  servePort = "8581";
  uiPort = toString config.services.homebridge.uiSettings.port;
in
{
  services.homebridge = {
    enable = true;
    openFirewall = true;
    # The LAN socket and Tailscale Serve use the client port on separate interfaces
    uiSettings = {
      host = "127.0.0.1";
      port = 8582;
    };
  };

  # Forward the LAN socket to Homebridge's loopback UI, including WebSockets
  systemd.sockets = lib.listToAttrs (
    map (interface: {
      name = "homebridge-lan-${interface}";
      value = {
        wantedBy = [ "sockets.target" ];
        listenStreams = [ "0.0.0.0:${servePort}" ];
        socketConfig = {
          BindToDevice = interface;
          Service = "homebridge-lan.service";
        };
      };
    }) config.networking.lanInterfaces
  );
  systemd.services.homebridge-lan = lib.mkIf (config.networking.lanInterfaces != [ ]) {
    wants = [ "homebridge.service" ];
    after = [ "homebridge.service" ];
    serviceConfig = {
      DynamicUser = true;
      ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd 127.0.0.1:${uiPort}";
    };
  };

  # Required so that Homebridge subrouters/service discovery works
  networking.firewall.trustedInterfaces = config.networking.lanInterfaces;

  services.tailscale.tags = lib.mkAfter [ "tag:homebridge" ];
  services.tailscale.machineServe.${servePort} = {
    target = "http://127.0.0.1:${uiPort}";
    depends = [ "homebridge.service" ];
  };
}

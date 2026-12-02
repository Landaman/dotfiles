{ config, lib, ... }:
lib.mkIf (config.networking.lanInterfaces != [ ]) {
  services.avahi = {
    enable = true;
    openFirewall = false;
    settings = {
      server.allow-interfaces = config.networking.lanInterfaces;
      publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
    };
  };

  networking.firewall.interfaces =
    lib.genAttrs config.networking.lanInterfaces
      (_: {
        allowedUDPPorts = [ 5353 ];
      });
}

{ config, lib, ... }:
{
  services.avahi = {
    enable = true;
    openFirewall = false;
    settings = {
      server.allow-interfaces = lib.mkDefault [ "wlan0" ];
      publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
    };
  };

  networking.firewall.interfaces =
    lib.genAttrs config.services.avahi.settings.server.allow-interfaces
      (_: {
        allowedUDPPorts = [ 5353 ];
      });
}

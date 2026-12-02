{ lib, ... }:
{
  options.networking.lanInterfaces = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Interfaces on which services may advertise and accept LAN connections.";
  };
}

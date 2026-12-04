{
  pkgs,
  ...
}:
{
  environment.systemPackages = [ pkgs.tailscale-gui ];
  menuBar.hiddenApps = [ "io.tailscale.ipn.macsys" ];

  system.defaults.CustomUserPreferences."io.tailscale.ipn.macsys".HideDockIcon = true;
}

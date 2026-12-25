{
  config,
  lib,
  pkgs,
  ...
}:
{
  home-manager.users.${config.user.username} = {
    programs.waybar = {
      enable = true;
      systemd.enable = true;
      settings.mainBar = {
        modules-right = [ "tray" ];
        tray = {
          icon-size = 20;
          spacing = 8;
        };
      };

      # Only paint the tray area of the top bar
      style = ''
        window#waybar { background: transparent; }
        #tray { background: #242424; padding: 4px 8px; }
      '';
    };

    # Both bars share one watcher on the user bus. Either display can start first
    systemd.user.services.headless-waybar = lib.mkIf config.headless.enable {
      Unit = {
        Description = "Tray host for headless Hyprland";
        Requires = [ "headless-hyprland.service" ];
        After = [ "headless-hyprland.service" ];
        PartOf = [ "headless-hyprland.service" ];
      };
      Service = {
        Environment = "WAYLAND_DISPLAY=%t/ah/wayland-1";
        UnsetEnvironment = "DISPLAY WAYLAND_SOCKET HYPRLAND_INSTANCE_SIGNATURE";
        ExecStart = lib.getExe pkgs.waybar;
        ExecStartPost = "${lib.getExe' pkgs.glib "gdbus"} wait --session --timeout 20 org.kde.StatusNotifierWatcher";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };
  };
}

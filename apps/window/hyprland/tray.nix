{ config, ... }:
{
  # Both desktops share the user bus. UWSM supplies the physical display,
  # so headless applications can register without a second bar or watcher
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

    # Let services ordered after Waybar wait for the shared watcher
    systemd.user.services.waybar.Service = {
      Type = "dbus";
      BusName = "org.kde.StatusNotifierWatcher";
    };
  };
}

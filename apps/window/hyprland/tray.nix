{
  config,
  lib,
  pkgs,
  ...
}:
let
  trayBar = {
    modules-right = [ "tray" ];
    tray = {
      icon-size = 20;
      spacing = 8;
    };
  };
  headlessConfig = pkgs.writeText "headless-waybar.json" (builtins.toJSON [ trayBar ]);
in
{
  home-manager.users.${config.user.username} = {
    programs.waybar = {
      enable = true;
      systemd.enable = true;
      settings.mainBar = trayBar // {
        modules-left = [ "hyprland/workspaces" ];
        "hyprland/workspaces" = {
          show-special = true;
          all-outputs = true;
          ignore-workspaces = [ "^(?!(special:)?minimized$).*" ];
          format = "{windows}";
          workspace-taskbar = {
            enable = true;
            icon-size = 20;
            format = "{icon} {title}";
            # Move just the clicked window out of the hidden workspace
            on-click-window = ''
              hyprctl dispatch 'hl.dsp.window.move({ window = "address:{address}", workspace = tostring(hl.get_active_workspace().id) })'
            '';
          };
        };
      };

      # Only paint the taskbar and tray areas
      style = ''
        window#waybar { background: transparent; }
        #workspaces button.taskbar-window, #tray { background: #242424; padding: 4px 8px; }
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
        ExecStart = "${lib.getExe pkgs.waybar} -c ${headlessConfig}";
        ExecStartPost = "${lib.getExe' pkgs.glib "gdbus"} wait --session --timeout 20 org.kde.StatusNotifierWatcher";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };
  };
}

{
  config,
  pkgs,
  lib,
  ...
}:
let
  hyprlandSession = "${lib.getExe config.programs.uwsm.package} start hyprland.desktop";
in
{
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  services.greetd = {
    enable = true;
    settings = {
      initial_session = {
        command = hyprlandSession;
        user = config.user.username;
      };
      default_session.command = "${pkgs.greetd}/bin/agreety --cmd ${lib.escapeShellArg hyprlandSession}";
    };
  };

  # The initial greetd session skips password entry, so unlock the keyring with the desktop
  security.pam.services.hyprlock.enableGnomeKeyring = true;

  home-manager.users.${config.user.username} = {
    home.packages = with pkgs; [
      grim
      wl-clipboard
    ];

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      configType = "lua";
      plugins = [ pkgs.hyprlandPlugins.hyprbars ];

      # UWSM owns the graphical session environment and service lifetime
      systemd.enable = false;
      extraConfig = ''
        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
        hl.bind("ALT + space", hl.dsp.exec_cmd("${lib.getExe pkgs.fuzzel}"))

        hl.config({ plugin = { hyprbars = { bar_height = 28, bar_text_size = 12 } } })
        hl.plugin.hyprbars.add_button({
          bg_color = "rgb(b42332)",
          fg_color = "rgb(ffffff)",
          size = 18,
          icon = "×",
          action = "hyprctl dispatch 'hl.dsp.window.close()'",
        })
        hl.plugin.hyprbars.add_button({
          bg_color = "rgb(f2bb45)",
          fg_color = "rgb(242424)",
          size = 18,
          icon = "−",
          action = [[hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:minimized", follow = false })']],
        })
      '';
    };

    programs = {
      fuzzel.enable = true;
      hyprlock = {
        enable = true;
        settings = {
          input-field = {
            monitor = "";
            size = "300, 50";
            position = "0, 0";
            placeholder_text = "Password";
          };
        };
      };
    };

    services.hyprpolkitagent.enable = true;

    services.hypridle = {
      enable = true;
      settings.general.lock_cmd = "${lib.getExe' pkgs.systemd "systemctl"} --user start hyprlock.service";
    };

    systemd.user.services.hyprlock = {
      Unit = {
        Description = "Lock the Hyprland session";
        After = [ "wayland-session-waitenv.service" ];
        PartOf = [ "graphical-session.target" ];
        # Keep the active lock client connected during Home Manager activation
        X-SwitchMethod = "keep-old";
      };
      Service.ExecStart = lib.getExe pkgs.hyprlock;
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}

{
  pkgs,
  config,
  lib,
  homeManager,
  _class,
  ...
}:
let
  username = config.user.username;
  herdrInstalled = lib.elem pkgs.herdr (config.home-manager.users.${username}.home.packages or [ ]);
  rexInstalled = lib.elem pkgs.rex (config.home-manager.users.${username}.home.packages or [ ]);
  closeStartupWindow = import ../../lib/close-startup-window.nix { inherit pkgs; } {
    appName = "Claude";
    windowClass = "com.anthropic.Claude";
  };
in
{
  home-manager.users.${username} = {
    # macOS gets the desktop app from Homebrew
    home.packages = lib.optionals (_class == "nixos") [ pkgs.claude-desktop ];

    programs.claude-code = {
      enable = true;
      package = pkgs.claude-code;
      inherit (config.agents) skills;
      mutableSettings = true;
      settings = lib.mkIf (config.agents.hooks != { }) {
        inherit (config.agents) hooks;
      };
    };

    home.activation.herdrClaudeIntegration = lib.mkIf herdrInstalled (
      # Setup herdr, which needs .claude to exist (it won't if you're installing)
      homeManager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p "$HOME/.claude"
        ${pkgs.herdr}/bin/herdr integration install claude
      ''
    );

    home.activation.rexClaudeIntegration = lib.mkIf rexInstalled (
      homeManager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run ${pkgs.rex}/bin/rex skill setup --agent claude
      ''
    );
  }
  // lib.optionalAttrs (_class == "nixos") {
    # The app's own run on startup setting writes an XDG autostart entry, which headless Hyprland never runs
    systemd.user.services.claude-desktop =
      lib.mkIf (config.headless.enable && (config.programs.hyprland.enable or false))
        {
          Unit = {
            Description = "Start Claude in the tray on headless Hyprland";
            Requires = [ "headless-hyprland.service" ];
            PartOf = [ "headless-hyprland.service" ];
            Wants = [ "headless-waybar.service" ];
            After = [
              "headless-hyprland.service"
              "headless-waybar.service"
            ];
          };
          Service = {
            Environment = "WAYLAND_DISPLAY=%t/ah/wayland-1";
            UnsetEnvironment = "DISPLAY WAYLAND_SOCKET HYPRLAND_INSTANCE_SIGNATURE";
            # --startup is what the app's own autostart entry passes
            ExecStart = "${lib.getExe pkgs.claude-desktop} --ozone-platform=wayland --startup";
            ExecStartPost = lib.getExe closeStartupWindow;
            Restart = "on-failure";
            RestartSec = "5s";
          };
          Install.WantedBy = [ "headless-hyprland.service" ];
        };
  };
}
// lib.optionalAttrs (_class == "darwin") {
  homebrew.casks = [ "claude" ];
  menuBar.hiddenApps = [ "com.anthropic.claudefordesktop" ];
}

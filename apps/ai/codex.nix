{
  _class,
  pkgs,
  config,
  lib,
  homeManager,
  ...
}:
let
  username = config.user.username;
  user = config.home-manager.users.${username};
  codexHome =
    if user.home.preferXdgDirectories then
      "${user.xdg.configHome}/codex"
    else
      "${user.home.homeDirectory}/.codex";

  # Return Codex trust entries for the merged matcher groups of one declared event
  hookTrustEntries =
    event: groups:
    let
      # Codex indexes PreToolUse as pre_tool_use, then by group and handler position
      eventKey = lib.toLower (
        lib.concatStringsSep "_" (
          lib.filter (word: word != "") (lib.flatten (builtins.split "([A-Z][a-z]*)" event))
        )
      );
      # Hash one handler with Codex's command defaults and its enclosing matcher
      entry =
        groupIndex: group: hookIndex: handler:
        let
          identity = group // {
            event_name = eventKey;
            hooks = [
              (
                {
                  async = false;
                  timeout = 600;
                }
                // handler
              )
            ];
          };
          key = "${codexHome}/config.toml:${eventKey}:${toString groupIndex}:${toString hookIndex}";
        in
        lib.nameValuePair key {
          trusted_hash = "sha256:${builtins.hashString "sha256" (builtins.toJSON identity)}";
        };
    in
    lib.concatLists (lib.imap0 (i: group: lib.imap0 (entry i group) group.hooks) groups);

  herdrInstalled = lib.elem pkgs.herdr (user.home.packages or [ ]);
  rexInstalled = lib.elem pkgs.rex (user.home.packages or [ ]);
  closeStartupWindow = import ../../lib/close-startup-window.nix { inherit pkgs; } {
    appName = "ChatGPT";
    windowClass = "chatgpt";
  };
in
{
  home-manager.users.${username} = {
    home = {
      activation.herdrCodexIntegration = lib.mkIf herdrInstalled (
        # Setup herdr, which needs .codex to exist (it won't if you're installing)
        homeManager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run mkdir -p "$HOME/.codex"
          ${pkgs.herdr}/bin/herdr integration install codex
        ''
      );

      activation.rexCodexIntegration = lib.mkIf rexInstalled (
        homeManager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${pkgs.rex}/bin/rex skill setup --agent codex
        ''
      );

      packages = (
        with pkgs;
        [
          chatgpt
        ]
      );
    };

    programs.codex = {
      enable = true;
      package = pkgs.codex;
      inherit (config.agents) skills;

      # Codex LOVES to change its settings
      mutableSettings = true;

      settings = {
        approvals_reviewer = "auto_review";
        sandbox_mode = "workspace-write";

        features = {
          hooks = true;
          memories = true;
        };

        desktop = {
          "ambient-suggestions-enabled" = true;
          preventSleepWhileRunning = true;
          "show-context-window-usage" = false;
          followUpQueueMode = "steer";
          "external-agent-import-sync-enabled" = false;
        };

        tui = {
          theme = "catppuccin-mocha";
          status_line = [
            "model-with-reasoning"
            "current-dir"
            "git-branch"
            "branch-changes"
            "approval-mode"
            "five-hour-limit"
            "weekly-limit"
            "used-tokens"
            "fast-mode"
            "estimated-thread-cost"
          ];
        };
      }
      // lib.optionalAttrs (config.agents.hooks != { }) {
        hooks = config.agents.hooks // {
          state = builtins.listToAttrs (
            lib.concatLists (lib.mapAttrsToList hookTrustEntries config.agents.hooks)
          );
        };
      };
    };
  }
  // lib.optionalAttrs (_class == "nixos") {
    systemd.user.services.chatgpt =
      lib.mkIf (config.headless.enable && (config.programs.hyprland.enable or false))
        {
          Unit = {
            Description = "Start ChatGPT in the tray on headless Hyprland";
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
            ExecStart = "${pkgs.chatgpt}/bin/chatgpt --ozone-platform=wayland";
            ExecStartPost = lib.getExe closeStartupWindow;
            Restart = "on-failure";
            RestartSec = "5s";
          };
          Install.WantedBy = [ "headless-hyprland.service" ];
        };
  };
}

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
  closeStartupWindow = pkgs.writeShellApplication {
    name = "close-chatgpt-startup-window";
    runtimeInputs = with pkgs; [
      hyprland
      jq
      systemd
      coreutils
    ];
    text = ''
      # Print the startup window address only when MAINPID owns a tray item
      startup_window() {
        local watcher=org.kde.StatusNotifierWatcher items
        items=$(busctl --user --json=short get-property "$watcher" /StatusNotifierWatcher \
          "$watcher" RegisteredStatusNotifierItems) || return 1
        busctl --user --json=short list | jq -e --argjson pid "$MAINPID" --argjson items "$items" '
          any(.[] | select(.pid == $pid); .name as $name | $items.data[] | startswith($name + "/"))
        ' >/dev/null || return 1

        XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR/ah" hyprctl -i 0 -j clients | jq -er --argjson pid "$MAINPID" '
          first(.[] | select(.pid == $pid and .class == "chatgpt" and .mapped) | .address) // empty
        '
      }

      for _ in {1..60}; do
        sleep 1
        address=$(startup_window) || continue
        # Electron can show the window again while startup is still in progress
        sleep 5
        [[ $(startup_window) == "$address" ]] || exit 0
        XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR/ah" hyprctl -i 0 dispatch "hl.dsp.window.close({window='address:$address'})"
        exit 0
      done

      # Leave the app usable if tray registration fails
      echo "ChatGPT window or tray item unavailable, skipping startup close" >&2
    '';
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
            ExecStartPost = "${closeStartupWindow}/bin/close-chatgpt-startup-window";
            Restart = "on-failure";
            RestartSec = "5s";
          };
          Install.WantedBy = [ "headless-hyprland.service" ];
        };
  };
}

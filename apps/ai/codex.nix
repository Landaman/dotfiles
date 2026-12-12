{
  pkgs,
  config,
  lib,
  homeManager,
  ...
}:
let
  username = config.user.username;
  herdrInstalled = lib.elem pkgs.herdr (config.home-manager.users.${username}.home.packages or [ ]);
  rexInstalled = lib.elem pkgs.rex (config.home-manager.users.${username}.home.packages or [ ]);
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
        inherit (config.agents) hooks;
      };
    };
  };
}

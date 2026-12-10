{
  config,
  homeManager,
  lib,
  pkgs,
  ...
}:
let
  username = config.user.username;
  herdrInstalled = lib.elem pkgs.herdr (config.home-manager.users.${username}.home.packages or [ ]);

  settings = {
    # Use the terminal's existing Catppuccin palette
    theme = "default";

    footer = {
      showModelEffort = true;
      showDirectory = true;
      showBranch = true;
      showCodeChanges = true;
      showSandbox = true;
      showYolo = true;
      showQuota = true;
      showContextWindow = true;
      showAiUsed = true;
      showAgent = false;
      showPullRequest = false;
      showSchedules = false;
    };
  };

  # Merge managed settings into Copilot's writable user settings file
  configureCopilot = pkgs.writeShellApplication {
    name = "configure-copilot";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = ''
      settings_dir="''${COPILOT_HOME:-$HOME/.copilot}"
      settings_file="$settings_dir/settings.json"
      mkdir -p -- "$settings_dir"

      updated_settings=$(mktemp "$settings_dir/.settings.XXXXXXXX")
      trap 'rm -f -- "$updated_settings"' EXIT

      if [[ -e "$settings_file" ]]; then
        jq -e --argjson managed ${lib.escapeShellArg (builtins.toJSON settings)} \
          '. * $managed' "$settings_file" > "$updated_settings"
      else
        printf '%s\n' ${lib.escapeShellArg (builtins.toJSON settings)} > "$updated_settings"
      fi

      mv -fT -- "$updated_settings" "$settings_file"
    '';
  };
in
{
  home-manager.users.${username}.home = {
    packages = [ pkgs.github-copilot-cli ];

    activation.configureCopilot = homeManager.lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run ${lib.getExe configureCopilot}
    '';

    # Configure Copilot first so Herdr can add its hook to the settings file
    activation.herdrCopilotIntegration = lib.mkIf herdrInstalled (
      homeManager.lib.hm.dag.entryAfter [ "configureCopilot" ] ''
        run ${pkgs.herdr}/bin/herdr integration install copilot
      ''
    );
  };
}

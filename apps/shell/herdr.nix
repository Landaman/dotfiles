{
  config,
  pkgs,
  lib,
  homeManager,
  ...
}:
let
  username = config.user.username;
in
{
  config.home-manager.users.${username} = {
    home.packages = [
      pkgs.herdr-desktop
      pkgs.herdr-core
    ];

    home.activation.signHerdr = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
      import ../../lib/mac-sign-app.nix { inherit pkgs homeManager; } {
        appName = "Herdr";
        keyName = "herdr";
      }
    );

    programs.herdr = {
      enable = true;
      package = pkgs.herdr;
      settings = {
        onboarding = false;
        keys.prefix = "ctrl+a";
        ui = {
          prompt_new_tab_name = false;
          toast.delivery = "terminal";
        };
      };
    };
  };
}

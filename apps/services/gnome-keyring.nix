{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Keep the host-specific TPM credential outside the Nix store
  credential = "%h/.config/credstore.encrypted/keyring-password";
  # GNOME reads the login keyring password from stdin
  startKeyring = pkgs.writeShellScript "start-gnome-keyring" ''
    exec /run/wrappers/bin/gnome-keyring-daemon --foreground --unlock --components=secrets \
      < "$CREDENTIALS_DIRECTORY/keyring-password"
  '';
in
{
  services.gnome.gnome-keyring.enable = true;

  # Start before either desktop can trigger D-Bus activation without the password
  home-manager.users.${config.user.username}.systemd.user.services.gnome-keyring =
    lib.mkIf config.headless.enable
      {
        Unit = {
          Description = "Unlock the GNOME login keyring";
          ConditionPathExists = credential;
          Before = [
            "headless-hyprland.service"
            "graphical-session-pre.target"
          ];
        };
        Service = {
          Type = "dbus";
          BusName = "org.freedesktop.secrets";
          LoadCredentialEncrypted = "keyring-password:${credential}";
          ExecStart = toString startKeyring;
          LimitCORE = "0";
        };
        Install.WantedBy = [ "default.target" ];
      };
}

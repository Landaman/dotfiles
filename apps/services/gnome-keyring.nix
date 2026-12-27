{ config, lib, ... }:
let
  user = config.users.users.${config.user.username};
  keyrings = "${user.home}/.local/share/keyrings";
in
{
  services.gnome.gnome-keyring.enable = true;

  # Autologin supplies no password. Seed a passwordless keyring on the encrypted
  # filesystem only when absent, leaving existing secrets intact.
  systemd.tmpfiles.rules = lib.mkIf config.headless.enable [
    "d ${keyrings} 0700 ${user.name} ${user.group} -"
    "f ${keyrings}/login.keyring 0600 ${user.name} ${user.group} - [keyring]\\ndisplay-name=Login\\n"
  ];
}

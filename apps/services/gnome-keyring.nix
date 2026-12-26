{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = config.users.users.${config.user.username};
  store = ".config/credstore.encrypted";
  # Keep the host-specific TPM credential outside the Nix store
  credential = "%h/${store}/keyring-password";
  # Drop privileges before writing into the user's home and never replace an existing credential
  installCredential = pkgs.writeShellScript "install-keyring-credential" ''
    set -eu
    umask 077
    cd "${user.home}"
    mkdir -p ${store}
    tmp=$(mktemp ${store}/.keyring-password.XXXXXX)
    trap 'rm -f "$tmp"' EXIT
    cat > "$tmp"
    systemd-creds decrypt --user --name=keyring-password "$tmp" - > /dev/null
    ln -T "$tmp" ${store}/keyring-password
  '';

  # GNOME reads the login keyring password from stdin
  startKeyring = pkgs.writeShellScript "start-gnome-keyring" ''
    exec /run/wrappers/bin/gnome-keyring-daemon --foreground --unlock --components=secrets \
      < "$CREDENTIALS_DIRECTORY/keyring-password"
  '';
in
{
  services.gnome.gnome-keyring.enable = true;

  # Only bootstrap fresh installs. Existing keyrings require their original password
  systemd.services.provision-gnome-keyring = lib.mkIf config.headless.enable {
    description = "Seal a new GNOME login keyring password to the host and Secure Boot policy";
    wantedBy = [ "home-manager-${user.name}.service" ];
    before = [ "home-manager-${user.name}.service" ];
    unitConfig = {
      RequiresMountsFor = user.home;
      ConditionPathExists = "!${user.home}/${store}/keyring-password";
      ConditionPathExistsGlob = "!${user.home}/.local/share/keyrings/*.keyring";
    };
    serviceConfig.Type = "oneshot";
    path = [
      pkgs.coreutils
      pkgs.util-linux
      config.systemd.package
    ];
    # The unprivileged systemd credential broker does not honor explicit PCR selection
    script = ''
      set -o pipefail
      head -c 32 /dev/urandom | base64 -w0 |
        systemd-creds encrypt --user --uid=${user.name} --name=keyring-password \
          --with-key=host+tpm2 --tpm2-pcrs=7 - - |
        setpriv --reuid=${user.name} --regid=${user.group} --init-groups ${installCredential}
    '';
  };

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

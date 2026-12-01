final: prev:
let
  linuxVersion = "26.1120.50957";
  sources = {
    aarch64-darwin = rec {
      version = "26.1120.50957";
      url = "https://persistent.oaistatic.com/codex-app-prod/ChatGPT-darwin-arm64-${version}.zip";
      hash = "sha256-LBZnH8qtUpGi9r4TXhKClh1TQmOcPbVVFKGvGogd3m8=";
    };
    aarch64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_arm64.deb";
      hash = "sha256-0RrbmhPSG8X1FIhZJCB68OhompeDKFUOOkOJWmlgPYk=";
    };
    x86_64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_amd64.deb";
      hash = "sha256-6Ks435bWBw/V1FgqYGSQY3coJDu1Kentrhmz8KbmZNI=";
    };
  };
  source = sources.${final.stdenv.hostPlatform.system} or null;
in
{
  chatgpt =
    if source == null then
      prev.chatgpt
    else
      prev.chatgpt.overrideAttrs (
        old:
        {
          inherit (source) version;
          src = final.fetchurl (removeAttrs source [ "version" ]);
        }
        // final.lib.optionalAttrs final.stdenv.hostPlatform.isLinux {
          # Use util-linux flock for the launcher's file descriptor locks
          passthru = old.passthru // {
            launcher = old.passthru.launcher.override { flock = final.util-linux; };
          };
        }
      );
}

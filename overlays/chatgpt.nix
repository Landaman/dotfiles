final: prev:
let
  linuxVersion = "26.1123.101703";
  sources = {
    aarch64-darwin = rec {
      version = "26.1123.101703";
      url = "https://persistent.oaistatic.com/codex-app-prod/ChatGPT-darwin-arm64-${version}.zip";
      hash = "sha256-Jy7erha8cCtuJe6wQBU7EM3iZgRkXorxTune0LyP40o=";
    };
    aarch64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_arm64.deb";
      hash = "sha256-lurbHDs+siZYSccd0bleqkghA7OUD/ihJQ+o6siYY5E=";
    };
    x86_64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_amd64.deb";
      hash = "sha256-lun+GgfX2Bj7p/0BZFpf+OxKm8cXy3ICjN9YbZj/pzE=";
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

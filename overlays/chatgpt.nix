final: prev:
let
  linuxVersion = "26.1209.22210";
  sources = {
    aarch64-darwin = rec {
      version = "26.1209.22210";
      url = "https://persistent.oaistatic.com/codex-app-prod/ChatGPT-darwin-arm64-${version}.zip";
      hash = "sha256-vEedtV4+iQzGhXnfPmP4TdgmrpIv7OGXFx8LKDOfaXE=";
    };
    aarch64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_arm64.deb";
      hash = "sha256-51K7I5eHx3LG3IlqM95ndhjHRQCuCx2v5rYzw9Yo0lw=";
    };
    x86_64-linux = {
      version = linuxVersion;
      url = "https://persistent.oaistatic.com/codex-app-prod/linux/deb/pool/main/c/chatgpt/chatgpt_${linuxVersion}_amd64.deb";
      hash = "sha256-gO0/HKTMTz58x9jEe8Ps+DS84uZqfa4VZxAVNjHCh7o=";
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
          passthru =
            old.passthru
            // {
              source = old.passthru.source // {
                inherit (source) version;
                src = removeAttrs source [ "version" ];
              };
            }
            // final.lib.optionalAttrs final.stdenv.hostPlatform.isLinux {
              # Use util-linux flock for the launcher's file descriptor locks
              launcher = old.passthru.launcher.override { flock = final.util-linux; };
            };
        }
        // final.lib.optionalAttrs final.stdenv.hostPlatform.isLinux {
          # Match the plugin sync call and marketplace rename in the newer bundle
          postPatch =
            builtins.replaceStrings
              [
                "replaceInBundle 1 '\"framework\"===(0,' '!0||\"framework\"===(0,'"
                "\\.rename\\(([A-Za-z0-9_$]+),([A-Za-z0-9_$]+)\\),\\2\\}finally\\{"
                ",\\2}finally{"
              ]
              [
                "replaceInBundle -E 1 '\"sync_plugins\",await ([A-Za-z0-9_$]+)\\(([A-Za-z0-9_$]+),([A-Za-z0-9_$]+),\"framework\"===\\(0,' '\"sync_plugins\",await \\1(\\2,\\3,!0||\"framework\"===(0,'"
                "\\.rename\\(([A-Za-z0-9_$]+),([A-Za-z0-9_$]+)\\);return ([A-Za-z0-9_$]+)\\.throwIfAborted\\(\\),\\2\\}catch\\("
                ";return \\3.throwIfAborted(),\\2}catch("
              ]
              old.postPatch;
        }
      );
}

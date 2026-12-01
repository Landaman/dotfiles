final: prev:
let
  version = "2.1.333";
in
{
  claude-code =
    (prev.claude-code.override {
      manifest = {
        inherit version;
        platforms = {
          darwin-arm64 = {
            binary = "claude";
            checksum = "sha256-9uboNxTLfXPGXiI14d9qAI9E5GaLPP7MHeqWMcgVnRI=";
          };
          linux-arm64 = {
            binary = "claude";
            checksum = "sha256-mPu2ZFcSEHaGz/xYE7HPkEhhHr9bfcwv6EPOv5X/dbI=";
          };
          linux-x64 = {
            binary = "claude";
            checksum = "sha256-2LTrhbffVEpy1pB3kEjsXv9gwUdfAM3U9z0MRzY0lns=";
          };
        };
      };
    }).overrideAttrs
      (old: {
        # Keep public roots alongside the locally trusted certificates returned on macOS
        installPhase =
          builtins.replaceStrings [ "unzstd -q $src -o $out/bin/claude" ] [ "cp $src $out/bin/claude" ]
            (
              if prev.stdenv.hostPlatform.isDarwin then
                builtins.replaceStrings
                  [ "--set-default CLAUDE_CODE_CERT_STORE system" ]
                  [ "--set-default CLAUDE_CODE_CERT_STORE bundled,system" ]
                  old.installPhase
              else
                old.installPhase
            );
      });
}

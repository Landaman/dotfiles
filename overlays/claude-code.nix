final: prev:
let
  version = "2.1.336";
in
{
  claude-code =
    (prev.claude-code.override {
      manifest = {
        inherit version;
        platforms = {
          darwin-arm64 = {
            binary = "claude";
            checksum = "sha256-X/fRMuprTHvteebVHWF1hafj3SS2m+xVkE++1oXkd3I=";
          };
          linux-arm64 = {
            binary = "claude";
            checksum = "sha256-WyB6DEeZ+LyWjkMBXqeDRJ32RnvVtORLVl0ZmvqtEmc=";
          };
          linux-x64 = {
            binary = "claude";
            checksum = "sha256-XTQEFl284nmeUjdTYaNwQVHJJ82xx9K0LseEeqIfJto=";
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

final: prev:
let
  version = "2.1.346";
in
{
  claude-code =
    (prev.claude-code.override {
      manifest = {
        inherit version;
        platforms = {
          darwin-arm64 = {
            binary = "claude";
            checksum = "sha256-ZfTztscy5CB9KuwzpWJC99VhdN5THHasesWvQC3GITY=";
          };
          linux-arm64 = {
            binary = "claude";
            checksum = "sha256-2l5aK4hsXRMizq638YcAf3+0O+1UIOVw2N5/E20vnvs=";
          };
          linux-x64 = {
            binary = "claude";
            checksum = "sha256-t2377RtzdRpUhbuNROoVMlhUkJrIIBCncUO2IQwiDQY=";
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

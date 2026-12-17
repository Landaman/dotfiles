_final: prev:
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  # Keep public roots alongside the locally trusted certificates returned on macOS
  claude-code = prev.claude-code.overrideAttrs (old: {
    installPhase =
      builtins.replaceStrings
        [ "--set-default CLAUDE_CODE_CERT_STORE system" ]
        [ "--set-default CLAUDE_CODE_CERT_STORE bundled,system" ]
        old.installPhase;
  });
}

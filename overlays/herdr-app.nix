_final: prev:
let
  desktop = prev.herdr-desktop;
in
prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
  # Fix the placeholder versions and seal the bundle without rebuilding Herdr
  herdr-desktop =
    prev.runCommand desktop.name
      {
        inherit (desktop) pname version meta;
        nativeBuildInputs = [ prev.rcodesign ];
      }
      ''
        cp -R ${desktop} "$out"
        chmod -R u+w "$out"
        app="$out/Applications/Herdr.app"
        substituteInPlace "$app/Contents/Info.plist" \
          --replace-fail '<key>CFBundleShortVersionString</key><string>0.0.1</string>' '<key>CFBundleShortVersionString</key><string>${desktop.version}</string>' \
          --replace-fail '<key>CFBundleVersion</key><string>1</string>' '<key>CFBundleVersion</key><string>${desktop.version}</string>'
        rcodesign sign "$app"
      '';
}

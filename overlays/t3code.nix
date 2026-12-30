final: prev:
let
  version = "0.1.18";
  appName = "T3 Code (Beta)";
  electron = final.electron_44;

  unwrapped = prev.t3code.unwrapped.overrideAttrs (
    finalAttrs: oldAttrs: {
      inherit version;

      src = final.fetchFromGitHub {
        owner = "pingdotgg";
        repo = "t3code";
        tag = "v${version}";
        hash = "sha256-XZCFcfX3hXEYxmWjqo+18tLf/pGuvkUye1K8WXK9L04=";
      };

      # Avoid invoking strip on every file in node_modules and the Electron bundle
      stripDebugList = [ "bin" ];

      pnpmDeps = final.fetchPnpmDeps {
        inherit (finalAttrs)
          pname
          version
          src
          pnpmWorkspaces
          prePnpmInstall
          ;
        pnpm = final.pnpm_12;
        fetcherVersion = 5;
        hash = "sha256-17nEz52MVS4lZkP5sPaOuLJAxJvj8AUhn0M5lm3eUZA=";
      };

      # Package before installPhase reinstalls without build tools such as electron-builder
      preInstall =
        oldAttrs.preInstall
        + final.lib.optionalString final.stdenv.hostPlatform.isDarwin ''
          # Packaged mode resolves both the desktop and backend from this root
          mkdir -p stage/apps/{desktop,server}
          cp -R apps/desktop/dist-electron stage/apps/desktop/
          cp -R apps/server/dist stage/apps/server/
          cat > stage/package.json <<'EOF'
          ${builtins.toJSON {
            name = "t3code";
            inherit version;
            description = "Control surface for coding agents";
            license = "MIT";
            author = "T3 Tools";
            main = "apps/desktop/dist-electron/boot.cjs";
          }}
          EOF
          cat > electron-builder.json <<'EOF'
          ${builtins.toJSON {
            appId = "com.t3tools.t3code";
            productName = appName;
            electronVersion = electron.version;
            directories.output = "bundle";
            asar = false;
            npmRebuild = false;
            publish = null;
            files = [
              "**/*"
              "!**/*.map"
            ];
            mac = {
              identity = null;
              category = "public.app-category.developer-tools";
              icon = "icon.icns";
            };
          }}
          EOF
          cp "$out/Applications/${appName}.app/Contents/Resources/t3code.icns" stage/icon.icns
          cp -R ${electron.dist} electron-dist
          chmod -R u+w electron-dist
          export CSC_IDENTITY_AUTO_DISCOVERY=false
          node apps/desktop/node_modules/electron-builder/cli.js \
            --projectDir stage --config "$PWD/electron-builder.json" \
            -c.electronDist="$PWD/electron-dist" --dir --mac --${final.stdenv.hostPlatform.node.arch}

          # Keep the privacy usage descriptions that nixpkgs imports from upstream
          ${final.python3.interpreter} - "$out/Applications/${appName}.app/Contents/Info.plist" \
            stage/bundle/mac*/'${appName}.app'/Contents/Info.plist <<'EOF'
          import plistlib, sys
          with open(sys.argv[1], "rb") as source, open(sys.argv[2], "rb") as target:
              old, new = plistlib.load(source), plistlib.load(target)
          new.update({k: v for k, v in old.items() if k.startswith("NS") and k.endswith("UsageDescription")})
          with open(sys.argv[2], "wb") as target:
              plistlib.dump(new, target)
          EOF

          rm -r "$out/Applications"
          mkdir -p "$out/Applications"
          mv stage/bundle/mac*/'${appName}.app' "$out/Applications/"
        '';

      postInstall =
        oldAttrs.postInstall
        + final.lib.optionalString final.stdenv.hostPlatform.isDarwin ''
          resources="$out/Applications/${appName}.app/Contents/Resources"
          app="$resources/app"
          cp -R "$out/libexec/t3code/apps/desktop/prod-resources" "$app/apps/desktop/"
          # Packaged mode looks for the Apple Speech helper among the bundle resources
          mkdir -p "$resources/apple-speech"
          ln -s "$out/libexec/t3code/native/apple-speech/build/${final.stdenv.hostPlatform.node.arch}/t3-apple-speech" \
            "$resources/apple-speech/t3-apple-speech"
          # Keep pnpm's native modules and executable helpers outside an archive
          ln -s "$out/libexec/t3code/node_modules" "$app/node_modules"
          for component in desktop server; do
            ln -s "$out/libexec/t3code/apps/$component/node_modules" "$app/apps/$component/node_modules"
          done
          rm "$out/bin/t3code-desktop"
          makeWrapper "$out/Applications/${appName}.app/Contents/MacOS/${appName}" \
            "$out/bin/t3code-desktop" --set T3CODE_DISABLE_AUTO_UPDATE true
        '';
    }
  );

  resourceMonitor =
    (prev.t3code.resourceMonitor.override {
      t3code-unwrapped = unwrapped;
    }).overrideAttrs
      (attrs: {
        cargoDeps = final.rustPlatform.fetchCargoVendor {
          inherit (attrs) src sourceRoot;
          hash = "sha256-QartZALjE2BxgfKcV3CJjtG6oSNE/Vcbz2ESx1UrRbk=";
        };

      });
in
{
  t3code = prev.t3code.override (
    {
      t3code-unwrapped = unwrapped;
      t3code-resource-monitor = resourceMonitor;
    }
    // final.lib.optionalAttrs final.stdenv.hostPlatform.isDarwin {
      # Apply upstream's optional provider environment to Finder launches too
      symlinkJoin =
        argsFor:
        final.symlinkJoin (
          finalAttrs:
          let
            args = argsFor finalAttrs;
          in
          args
          // {
            postBuild = args.postBuild + ''
              rm -r "$out/Applications/${appName}.app"
              cp -R '${unwrapped}/Applications/${appName}.app' "$out/Applications/"
              chmod -R u+w "$out/Applications/${appName}.app"
              app="$out/Applications/${appName}.app/Contents/Resources/app"

              # Capture only upstream's optional runtime environment, without the build PATH
              env -u PATH -u T3CODE_RESOURCE_MONITOR_PATH -u T3CODE_CLOUDFLARED_PATH \
                -u T3CODE_DESKTOP_LAUNCHER_PATH \
                -u T3CODE_TELEMETRY_ENABLED ELECTRON_RUN_AS_NODE=1 \
                "$out/bin/t3code-desktop" -e '
                  const fs = require("node:fs");
                  const path = require("node:path");
                  const app = process.argv[1];
                  fs.writeFileSync(path.join(app, "nix-environment.json"), JSON.stringify({
                    providerPath: process.env.PATH,
                    resourceMonitorPath: process.env.T3CODE_RESOURCE_MONITOR_PATH,
                    cloudflaredPath: process.env.T3CODE_CLOUDFLARED_PATH,
                    telemetryEnabled: process.env.T3CODE_TELEMETRY_ENABLED,
                    launcherPath: process.env.T3CODE_DESKTOP_LAUNCHER_PATH,
                  }));
                  const manifestPath = path.join(app, "package.json");
                  const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
                  manifest.main = "nix-entry.cjs";
                  fs.writeFileSync(manifestPath, JSON.stringify(manifest));
                ' "$app"

              # Keep Electron as CFBundleExecutable so LaunchServices retains its real PID
              cat > "$app/nix-entry.cjs" <<'EOF'
              const { providerPath, resourceMonitorPath, cloudflaredPath, telemetryEnabled, launcherPath } = require("./nix-environment.json");
              if (providerPath) {
                process.env.PATH = [providerPath, process.env.PATH].filter(Boolean).join(require("node:path").delimiter);
              }
              if (resourceMonitorPath && process.env.T3CODE_RESOURCE_MONITOR_PATH === undefined) {
                process.env.T3CODE_RESOURCE_MONITOR_PATH = resourceMonitorPath;
              }
              if (cloudflaredPath && process.env.T3CODE_CLOUDFLARED_PATH === undefined) {
                process.env.T3CODE_CLOUDFLARED_PATH = cloudflaredPath;
              }
              if (telemetryEnabled !== undefined && process.env.T3CODE_TELEMETRY_ENABLED === undefined) {
                process.env.T3CODE_TELEMETRY_ENABLED = telemetryEnabled;
              }
              if (launcherPath && process.env.T3CODE_DESKTOP_LAUNCHER_PATH === undefined) {
                process.env.T3CODE_DESKTOP_LAUNCHER_PATH = launcherPath;
              }
              process.env.T3CODE_DISABLE_AUTO_UPDATE = "true";
              require("./apps/desktop/dist-electron/boot.cjs");
              EOF
              rm "$out/bin/t3code-desktop"
              # Electron needs the bundle executable's argv[0] to locate its helpers
              makeWrapper "$out/Applications/${appName}.app/Contents/MacOS/${appName}" "$out/bin/t3code-desktop"
            '';
          }
        );
    }
  );
}

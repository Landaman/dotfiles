# Return a Home Manager activation step for a copied app and its persistent signing key
{ pkgs, homeManager }:
{ appName, keyName }:
let
  sign = pkgs.writeShellScript "sign-${keyName}" ''
    set -eu
    umask 077
    app="$HOME/Applications/Home Manager Apps/${appName}.app"
    identity="$HOME/Library/Application Support/${keyName}-signing/identity.pem"
    mkdir -p "$(dirname "$identity")"

    # Keep the private key outside the store and reuse it across updates
    if [[ ! -e "$identity" ]]; then
      ${pkgs.rcodesign}/bin/rcodesign generate-self-signed-certificate -C /dev/null \
        --person-name "Local ${appName}" --validity-days 7300 \
        --pem-unified-file "$identity.tmp"
      mv "$identity.tmp" "$identity"
    fi

    ${pkgs.rcodesign}/bin/rcodesign sign -C /dev/null --timestamp-url none \
      --pem-file "$identity" --exclude 'Contents/Resources/**' "$app"
    /usr/bin/codesign --verify "$app"
  '';
in
# copyApps restores the ad hoc signature on every activation
homeManager.lib.hm.dag.entryAfter [ "copyApps" ] ''
  run ${sign}
''

# Build an ExecStartPost script that closes a tray app's startup window on headless Hyprland
# pkgs: package set providing the script's tools
# appName: display name of the app, used in the script name and messages
# windowClass: Hyprland class of the startup window
# Returns the script package, its binary is close-<lowercase appName>-startup-window
{ pkgs }:
{ appName, windowClass }:
pkgs.writeShellApplication {
  name = "close-${pkgs.lib.toLower appName}-startup-window";
  runtimeInputs = with pkgs; [
    hyprland
    jq
    systemd
    coreutils
  ];
  text = ''
    # Print the startup window address only when MAINPID owns a tray item
    startup_window() {
      local watcher=org.kde.StatusNotifierWatcher items
      items=$(busctl --user --json=short get-property "$watcher" /StatusNotifierWatcher \
        "$watcher" RegisteredStatusNotifierItems) || return 1
      busctl --user --json=short list | jq -e --argjson pid "$MAINPID" --argjson items "$items" '
        any(.[] | select(.pid == $pid); .name as $name | $items.data[] | startswith($name + "/"))
      ' >/dev/null || return 1

      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR/ah" hyprctl -i 0 -j clients | jq -er --argjson pid "$MAINPID" '
        first(.[] | select(.pid == $pid and .class == "${windowClass}" and .mapped) | .address) // empty
      '
    }

    for _ in {1..60}; do
      sleep 1
      address=$(startup_window) || continue
      # Electron can show the window again while startup is still in progress
      sleep 5
      [[ $(startup_window) == "$address" ]] || exit 0
      XDG_RUNTIME_DIR="$XDG_RUNTIME_DIR/ah" hyprctl -i 0 dispatch "hl.dsp.window.close({window='address:$address'})"
      exit 0
    done

    # Leave the app usable if tray registration fails
    echo "${appName} window or tray item unavailable, skipping startup close" >&2
  '';
}

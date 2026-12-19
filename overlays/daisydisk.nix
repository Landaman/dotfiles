final: prev: {
  # DaisyDisk replaces the archive at its unversioned download URL
  daisydisk =
    if prev.lib.versionOlder prev.daisydisk.version "4.34.5" then
      prev.daisydisk.overrideAttrs {
        version = "4.34.5";
        src = final.fetchzip {
          url = "https://daisydiskapp.com/download/DaisyDisk.zip";
          hash = "sha256-Tci4m50n1kEitrhtNKgLVp9OLsnyzR0iM+PVXRtGqDQ=";
          stripRoot = false;
        };
      }
    else
      prev.daisydisk;
}

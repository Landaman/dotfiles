{ _class, ... }:
{
  imports = [
    (if _class == "nixos" then ./hyprland else ./aerospace.nix)
  ];
}

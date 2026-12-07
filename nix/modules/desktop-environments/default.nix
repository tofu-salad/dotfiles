{
  config,
  lib,
  ...
}:
let
  enabledDesktops = lib.filter (name: config.desktop.${name}.enable) [
    "gnome"
    "kde"
    "hyprland"
    "niri"
    "sway"
  ];
in
{
  imports = [
    ./gnome.nix
    ./kde.nix
    ./hyprland.nix
    ./niri.nix
    ./sway.nix
    ./wm-common.nix
  ];

  assertions = [
    {
      assertion = lib.length enabledDesktops <= 1;
      message = ''
        Multiple desktops enabled: ${lib.concatStringsSep ", " enabledDesktops}.
        Only one of gnome/kde/hyprland/niri/sway may be enabled.
      '';
    }
  ];
}

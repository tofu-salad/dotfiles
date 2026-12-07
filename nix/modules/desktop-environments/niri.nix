{
  config,
  lib,
  pkgs,
  ...
}:

with lib;
let
  cfg = config.desktop.niri;
in
{
  options.desktop.niri.enable = mkEnableOption "Niri";
  config = mkIf cfg.enable {
    programs.niri.enable = true;

    services.gnome.localsearch.enable = true;

    qt = {
      enable = true;
      platformTheme = "qt5ct";
    };

    environment.systemPackages = with pkgs; [
      xwayland-satellite

      libsForQt5.qt5ct
      adwaita-qt
      adwaita-qt6
    ];
  };
}

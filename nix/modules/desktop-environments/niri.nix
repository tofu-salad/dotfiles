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

    programs.dconf.profiles.user.databases = [
      {
        lockAll = true;
        settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
          };
        };
      }
    ];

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

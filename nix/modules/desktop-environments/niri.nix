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
    display.manager = "greetd";
    programs.niri.enable = true;

    security.polkit.enable = true;

    programs.dconf.enable = true;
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
    services.gnome.gnome-keyring.enable = true;
    services.gvfs.enable = true;
    services.udisks2.enable = true;
    services.gnome.localsearch.enable = true;

    qt = {
      enable = true;
      platformTheme = "qt5ct";
    };

    systemd.user.services.polkit-gnome-authentication-agent-1 = {
      description = "polkit-gnome-authentication-agent-1";
      wantedBy = [ "graphical-session.target" ];
      wants = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };

    systemd.user.services.mako = {
      description = "mako notification daemon";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.mako}/bin/mako";
        Restart = "on-failure";
      };
    };

    systemd.user.services.waybar = {
      description = "waybar";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.waybar}/bin/waybar";
        Restart = "on-failure";
      };
    };

    systemd.user.services.swaybg = {
      description = "wallpaper";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.swaybg}/bin/swaybg -m fill -i '%h/Pictures/wallpapers/minu-phone.png'";
        Restart = "on-failure";
      };
    };

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };

    environment.systemPackages = with pkgs; [
      ghostty
      fuzzel
      mako
      waybar
      swaybg
      pwvucontrol
      wl-clipboard

      nautilus
      baobab
      file-roller
      loupe
      papers

      gnome-calculator
      gnome-characters
      gnome-font-viewer
      gnome-text-editor
      gnome-disk-utility
      libsForQt5.qt5ct

      adwaita-qt
      adwaita-qt6
      adwaita-icon-theme
      adwaita-icon-theme-legacy

      xwayland-satellite

      grim
      hyprpicker
      slurp
      brightnessctl
      playerctl
      libnotify
    ];

    fonts.packages = with pkgs; [
      nerd-fonts.adwaita-mono
      adwaita-fonts
    ];
  };
}

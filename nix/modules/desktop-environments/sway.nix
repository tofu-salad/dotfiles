{
  config,
  lib,
  pkgs,
  ...
}:

with lib;
let
  cfg = config.desktop.sway;
in
{
  options.desktop.sway.enable = mkEnableOption "Sway";
  config = mkIf cfg.enable {
    display.manager = "greetd";
    programs.sway = {
      enable = true;
      wrapperFeatures.gtk = true;
      extraPackages = with pkgs; [
        adwaita-icon-theme
        gnome-themes-extra
      ];
    };

    # Sway does not start systemd's graphical-session.target on its own, so
    # services wanted by it (swaybg, swayidle, polkit agent) never start.
    # UWSM imports the Wayland environment and starts the session targets.
    programs.uwsm = {
      enable = true;
      waylandCompositors.sway = {
        prettyName = "Sway";
        comment = "Sway compositor managed by UWSM";
        binPath = "/run/current-system/sw/bin/sway";
      };
    };

    environment.systemPackages = with pkgs; [
      ghostty
      wl-clipboard
      fuzzel
      mako
      waybar
      swaybg
      nemo-with-extensions
      # screenshots
      grim
      slurp
      hyprpicker
      sway-contrib.grimshot
      libnotify
      brightnessctl
      playerctl
      pulseaudio
    ];
    services.gvfs.enable = true;
    programs.dconf.enable = true;

    services.gnome.gnome-keyring.enable = true;
    security.pam.services = {
      greetd.enableGnomeKeyring = true;
      swaylock.enableGnomeKeyring = true;
    };

    fonts.packages = with pkgs; [
      ibm-plex
    ];

    # screen sharing
    xdg.portal = {
      enable = true;
      wlr.enable = true;
      wlr.settings.screencast = {
        chooser_type = "dmenu";
        chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel --dmenu --hide-prompt --lines 3 --width 30 --minimal-lines";
      };
    };
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };

    # services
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

    systemd.user.services.swayidle = {
      description = "swayidle";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.swayidle}/bin/swayidle -w timeout 300 '${pkgs.swaylock}/bin/swaylock -f' timeout 600 '${pkgs.sway-unwrapped}/bin/swaymsg \"output * power off\"' resume '${pkgs.sway-unwrapped}/bin/swaymsg \"output * power on\"' before-sleep '${pkgs.swaylock}/bin/swaylock -f'";
        Restart = "on-failure";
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

    security.polkit.enable = true;
    systemd.user.services.polkit-gnome-authentication-agent-1 = {
      description = "polkit-gnome-authentication-agent-1";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
        Restart = "on-failure";
        RestartSec = 1;
        TimeoutStopSec = 10;
      };
    };
  };
}

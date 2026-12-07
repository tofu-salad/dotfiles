{
  config,
  lib,
  pkgs,
  ...
}:
let
  enabled =
    config.desktop.sway.enable || config.desktop.niri.enable || config.desktop.hyprland.enable;
in
{
  config = lib.mkIf enabled {
    display.manager = "greetd";

    security = {
      polkit.enable = true;
      pam.services = {
        greetd.enableGnomeKeyring = true;
        swaylock.enableGnomeKeyring = true;
      };
    };

    programs.dconf.enable = true;

    services = {
      gnome.gnome-keyring.enable = true;
      gvfs.enable = true;
      udisks2.enable = true;
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
      };
    };

    fonts.packages = with pkgs; [
      adwaita-fonts
      ibm-plex
      nerd-fonts.symbols-only
      noto-fonts
      noto-fonts-color-emoji
    ];

    environment.systemPackages = with pkgs; [
      adwaita-icon-theme

      # panel, launcher, notifications, terminal
      fuzzel
      kitty
      mako
      swaybg
      waybar

      # clipboard and screenshots
      grim
      hyprpicker
      libnotify
      slurp
      sway-contrib.grimshot
      wl-clip-persist
      wl-clipboard

      # hardware and media
      brightnessctl
      playerctl
      pulseaudio
      pwvucontrol

      # desktop integration
      gnome-disk-utility
      networkmanagerapplet
      udiskie

      # apps
      file-roller
      gnome-calculator
      mpv
      nemo-with-extensions
      swayimg

      # idle and lock
      swayidle
      swaylock
    ];

    systemd.user.services = {
      mako = {
        description = "mako notification daemon";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.mako}/bin/mako";
          Restart = "on-failure";
        };
      };

      network-manager-applet = {
        description = "Network Manager applet";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.networkmanagerapplet}/bin/nm-applet --indicator";
          Restart = "on-failure";
        };
      };

      polkit-gnome-authentication-agent-1 = {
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

      swaybg = {
        description = "wallpaper";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.swaybg}/bin/swaybg -m fill -i '%h/Pictures/wallpapers/minu-phone.png'";
          Restart = "on-failure";
        };
      };

      swayidle = {
        description = "swayidle";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.swayidle}/bin/swayidle -w timeout 300 '${pkgs.swaylock}/bin/swaylock -f' before-sleep '${pkgs.swaylock}/bin/swaylock -f'";
          Restart = "on-failure";
        };
      };

      udiskie = {
        description = "udiskie removable media automounter";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.udiskie}/bin/udiskie --tray";
          Restart = "on-failure";
        };
      };

      waybar = {
        description = "waybar";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.waybar}/bin/waybar";
          Restart = "on-failure";
        };
      };

      wl-clip-persist = {
        description = "Keep Wayland clipboard contents after app exit";
        wantedBy = [ "graphical-session.target" ];
        partOf = [ "graphical-session.target" ];
        after = [ "graphical-session.target" ];
        serviceConfig = {
          ExecStart = "${pkgs.wl-clip-persist}/bin/wl-clip-persist --clipboard regular";
          Restart = "on-failure";
        };
      };
    };
  };
}

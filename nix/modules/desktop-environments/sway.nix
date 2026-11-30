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

    environment.systemPackages = with pkgs; [
      wl-clipboard
      fuzzel
      mako
      waybar
      swaybg
      # screenshots
      grim
      slurp
      sway-contrib.grimshot
      ghostty
    ];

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
    };
    services.pipewire = {
    	enable = true;
	alsa.enable = true;
	pulse.enable = true;
    };
  };
}

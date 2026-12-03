{
  config,
  lib,
  pkgs,
  ...
}:

with lib;
let
  cfg = config.desktop.kde;

  # All system fonts merged into one tree, so Flatpak can see them
  aggregatedFonts = pkgs.buildEnv {
    name = "system-fonts";
    paths = config.fonts.packages;
    pathsToLink = [ "/share/fonts" ];
  };

  mkRoSymBind = path: {
    device = path;
    fsType = "fuse.bindfs";
    options = [
      "ro"
      "resolve-symlinks"
      "x-gvfs-hide"
    ];
  };
in
{
  options.desktop.kde.enable = mkEnableOption "KDE";
  config = mkIf cfg.enable {
    services = {
      desktopManager.plasma6.enable = true;
      displayManager.plasma-login-manager.enable = true;
    };

    environment.plasma6.excludePackages = with pkgs.kdePackages; [
      discover
      elisa
      khelpcenter
      konsole
      plasma-browser-integration
    ];

    environment.systemPackages = with pkgs; [
      kitty
      wl-clipboard
    ];

    fonts.fontDir.enable = true;
    fonts.packages = with pkgs; [
      ibm-plex
      adwaita-fonts
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      dejavu_fonts
      liberation_ttf
    ];

    # Make fonts visible to Flatpak at /usr/share/fonts
    system.fsPackages = [ pkgs.bindfs ];
    fileSystems."/usr/share/fonts" = mkRoSymBind "${aggregatedFonts}/share/fonts";

    security.rtkit.enable = true;
    services = {
      pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
      };
    };
  };
}

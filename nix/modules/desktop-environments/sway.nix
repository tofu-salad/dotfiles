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

    # screen sharing
    xdg.portal = {
      enable = true;
      wlr.enable = true;
      wlr.settings.screencast = {
        chooser_type = "dmenu";
        chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel --dmenu --hide-prompt --lines 3 --width 30 --minimal-lines";
      };
    };
  };
}

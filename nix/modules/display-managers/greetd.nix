{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
{
  config = mkIf (config.display.manager == "greetd") {
    services.greetd = {
      enable = true;
      useTextGreeter = true;
      settings = {
        default_session = {
          # UWSM links /share/wayland-sessions into the system profile, which
          # makes tuigreet list every session twice. Point it at NixOS's
          # deduplicated session directory instead of scanning XDG_DATA_DIRS.
          command = mkDefault ''
            ${pkgs.tuigreet}/bin/tuigreet \
            --time --remember --remember-session \
            --sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions
          '';
        };
      };
    };
  };
}

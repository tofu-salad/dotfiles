{
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "ignore";
  };
  services.avahi.enable = true;
  services.resolved.enable = true;
  services.tailscale.enable = true;
  services.flatpak.enable = true;

  virtualisation.docker = {
    enable = true;
  };
}

{
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
  ];

  desktop.sway.enable = true;
  screenCastChromecast.enable = true;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "hyperv-vm";

  users.users."tofu" = {
    isNormalUser = true;
    description = "tofu";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  environment.systemPackages = with pkgs; [
    neovim
    git
    gh
    wget
    brave-origin
  ];
  services.openssh.enable = true;

  virtualisation.hypervGuest.enable = true;
  system.stateVersion = "26.05";
}

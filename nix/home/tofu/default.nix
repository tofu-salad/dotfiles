{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  repoDotfiles = "${config.home.homeDirectory}/dotfiles/dots";

  configs = [
    "fish"
    "foot"
    "fuzzel"
    "ghostty"
    "hypr"
    "kitty"
    "mako"
    "mpv"
    "networkmanager-dmenu"
    "niri"
    "nvim"
    "rofi"
    "sway"
    "swaylock"
    "waybar"
  ];

  files = [
    ".bashrc"
    ".bash_profile"
    ".tmux.conf"
  ];

  mkSymlink = recursive: force: name: {
    source = config.lib.file.mkOutOfStoreSymlink "${repoDotfiles}/${name}";
    inherit recursive force;
  };

  links =
    mk: names:
    builtins.listToAttrs (
      map (name: {
        name = name;
        value = mk name;
      }) names
    );

  tiling =
    osConfig != null
    && lib.any (desktop: lib.attrByPath [ "desktop" desktop "enable" ] false osConfig) [
      "sway"
      "niri"
      "hyprland"
    ];
in
{
  home = {
    username = lib.mkDefault "tofu";
    homeDirectory = lib.mkDefault "/home/${config.home.username}";
    stateVersion = "26.05";
  };

  programs.home-manager.enable = true;
  programs.direnv.enable = true;

  gtk = lib.mkIf tiling {
    enable = true;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    colorScheme = "dark";
  };

  home.pointerCursor = lib.mkIf tiling {
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
  };

  home.packages = (
    with pkgs;
    [
      # cli
      btop
      curl
      fd
      fish
      fzf
      gh
      git
      jq
      ripgrep
      tree
      unzip
      wget
      nixfmt

      # archives
      p7zip
      unrar

      # dev
      cargo
      gcc
      gnumake
      neovim
      nixd
      tree-sitter
      vim

      # deps
      tmux
    ]
  );

  home.file = (links (mkSymlink false false) files) // {
    "Pictures/wallpapers" = {
      source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/wallpapers";
      recursive = true;
    };
  };

  xdg.configFile = links (mkSymlink true true) configs;
}

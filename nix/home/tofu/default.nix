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

  papirus = pkgs.papirus-icon-theme;

  # Papirus-Dark ships no NetworkManager panel icons, so borrow them from
  # Papirus (they use currentColor and are light enough for a dark bar).
  papirusDarkNm = pkgs.runCommand "papirus-dark-nm" { } ''
    mkdir -p $out/share/icons/Papirus-Dark-NM
    cat > $out/share/icons/Papirus-Dark-NM/index.theme <<EOF
    [Icon Theme]
    Name=Papirus-Dark-NM
    Comment=Papirus-Dark with NetworkManager panel icons
    Inherits=Papirus-Dark,Papirus,hicolor
    Directories=16x16/panel,22x22/panel,24x24/panel

    [16x16/panel]
    Context=Status
    Size=16
    Type=Fixed

    [22x22/panel]
    Context=Status
    Size=22
    Type=Fixed

    [24x24/panel]
    Context=Status
    Size=24
    Type=Fixed
    EOF

    for size in 16x16 22x22 24x24; do
      mkdir -p $out/share/icons/Papirus-Dark-NM/$size/panel
      ln -s ${papirus}/share/icons/Papirus/$size/panel/nm-*.svg $out/share/icons/Papirus-Dark-NM/$size/panel/
    done
  '';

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
      name = "Papirus-Dark-NM";
      package = papirusDarkNm;
    };
    colorScheme = "dark";
  };

  home.pointerCursor = {
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
  };

  home.packages =
    (with pkgs; [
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
    ])
    ++ lib.optionals tiling [ pkgs.papirus-icon-theme ];

  home.file = (links (mkSymlink false false) files) // {
    "Pictures/wallpapers" = {
      source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/wallpapers";
      recursive = true;
    };
  };

  xdg.configFile = links (mkSymlink true true) configs;
}

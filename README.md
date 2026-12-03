# tofusalad nix dotfiles

NixOS system config + home-manager user config, managed as a flake.

## structure

```
flake.nix                  # flake entry point (system + home)
nix/
  home/
    default.nix            # NixOS wiring for home-manager
    tofu/default.nix       # portable user config (works standalone)
  hosts/
    common.nix             # shared NixOS plumbing (time, locale, nix, networking, overlays)
    desktop/               # niri+tiling WM system
    laptop/                # KDE system
    vm/                    # Hyprland VM (autologin)
  modules/                 # optional system modules (desktop, display, gaming...)
  overlays/                # unstable-packages overlay
dots/                      # home configs symlinked by home-manager (fish, foot, mpv, niri, nvim)
```

## usage

1. clone the repo.
2. rebuild:

```sh
cd ~/dotfiles
make desktop    # or: make laptop / make vm
```

On a fresh install use `make new/<host>`, which regenerates the machine's
`hardware-configuration.nix` via `nixos-generate-config --show-hardware-config`
(tracked, so flakes can see it) before rebuilding.

## home-manager

`nix/home/tofu/default.nix` is the desktop user config: packages, fish/direnv, and
symlinks into `dots/` via `mkOutOfStoreSymlink` (edit files, no rebuild
needed). Applied automatically on desktop/laptop/vm rebuilds. It is portable
and can be used outside NixOS (any distro with Nix + flakes):

```sh
home-manager switch --flake .#tofu
# or
make home
```

## non-NixOS / plain dotfiles

`dots/` also works as a plain dotfiles tree, so you can use it on a server
without home-manager:

```sh
nix develop          # provides make (and stow, if you want it)
make stow/home       # symlink ~/.bashrc, ~/.bash_profile and ~/.tmux.conf
make stow/config     # symlink ~/.config/* into this repo
```

`make stow/home` symlinks `dots/.bashrc`, `dots/.bash_profile` and
`dots/.tmux.conf` into `$HOME`. `make stow/config` symlinks each `dots/<name>`
directory into `$HOME/.config/<name>` (fish, nvim, and the rest). The symlinks
are created directly by the Makefile; GNU Stow is not required. Both refuse to
overwrite existing files; move or remove them first.

## commands

```
make help                - Show available commands
make stow/home           - Symlink only ~/.bashrc, ~/.bash_profile, ~/.tmux.conf
make stow/config         - Symlink XDG configs into ~/.config
make home                - Apply home-manager config (tofu)
make desktop             - Rebuild system for desktop
make laptop              - Rebuild system for laptop
make vm                  - Rebuild system for vm

make update/all          - Update all inputs
make update/stable       - Update nixpkgs
make update/unstable     - Update nixpkgs-unstable

make format              - Format nix files (uses formatter from flake)
```
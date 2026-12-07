{
  description = "tofu salad nix flake";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      home-manager,
      nixpkgs,
      self,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      inherit (self) outputs;
      mkHost =
        modules:
        nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs outputs;
          };
          inherit modules;
        };
    in
    {
      overlays = import ./nix/overlays { inherit inputs; };
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
      devShells.${system}.default = nixpkgs.legacyPackages.${system}.mkShell {
        packages = with nixpkgs.legacyPackages.${system}; [
          gnumake
          stow
        ];
      };
      nixosConfigurations = {
        desktop = mkHost [
          home-manager.nixosModules.home-manager
          ./nix/home
          ./nix/hosts/common.nix
          ./nix/modules
          ./nix/hosts/desktop
        ];
        laptop = mkHost [
          home-manager.nixosModules.home-manager
          ./nix/home
          ./nix/hosts/common.nix
          ./nix/modules
          ./nix/hosts/laptop
        ];
        vm = mkHost [
          home-manager.nixosModules.home-manager
          ./nix/home
          ./nix/hosts/common.nix
          ./nix/modules/desktop-environments
          ./nix/modules/display-managers
          ./nix/modules/screencast-chromecast.nix
          ./nix/hosts/vm
        ];
      };
      homeConfigurations.tofu = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          ./nix/home/tofu
        ];
      };
    };
}

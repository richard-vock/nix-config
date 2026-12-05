{
  description = "Richard Vock's NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-tailscale.url = "github:nixos/nixpkgs/c555305170f8bdcc9d420912c04cdf3d6d61d08c";
    artcraft-nix = {
      url = "github:axioncs/artcraft-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs2211.url = "github:nixos/nixpkgs/nixos-22.11";
    nixos-hardware.url = "github:nixos/nixos-hardware";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    utils = {
      url = "github:gytis-ivaskevicius/flake-utils-plus";
    };
    stylix.url = "github:danth/stylix";
    base16-schemes.url = "github:tinted-theming/base16-schemes";
    base16-schemes.flake = false;
    nixvim.url = "github:nix-community/nixvim";
    sops-nix.url = "github:Mic92/sops-nix";
    # inputs.sops-nix.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs2211,
      nixos-hardware,
      home-manager,
      stylix,
      sops-nix,
      base16-schemes,
      utils,
      ...
    }@inputs:
    let
      mkSystem =
        {
          system,
          modules,
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            {
              nixpkgs.config.allowUnfree = true;
            }
          ]
          ++ modules;
          specialArgs = { inherit inputs; };
        };
    in
    {
      nixosModules = import ./modules { lib = nixpkgs.lib; };
      nixosConfigurations = {
        home = mkSystem {
          system = "x86_64-linux";
          modules = [
            utils.nixosModules.autoGenFromInputs
            home-manager.nixosModules.home-manager
            stylix.nixosModules.stylix
            sops-nix.nixosModules.sops
            ./hosts/home/configuration.nix
          ];
        };
        tuxedo = mkSystem {
          system = "x86_64-linux";
          modules = [
            utils.nixosModules.autoGenFromInputs
            home-manager.nixosModules.home-manager
            stylix.nixosModules.stylix
            ./hosts/tuxedo/configuration.nix
          ];
        };
        office = mkSystem {
          system = "x86_64-linux";
          modules = [
            utils.nixosModules.autoGenFromInputs
            home-manager.nixosModules.home-manager
            stylix.nixosModules.stylix
            sops-nix.nixosModules.sops
            ./hosts/office/configuration.nix
          ];
        };
      };
    };
}

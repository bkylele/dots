{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixos-hardware,
      ...
    }@inputs:
    let
      eachSystem = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed;
      pkgsFor = system: import nixpkgs { inherit system; };
    in
    {

      nixosConfigurations = {
        buggy = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };

          modules = [
            ./hosts/buggy/configuration.nix
            nixos-hardware.nixosModules.microsoft-surface-pro-intel
            inputs.nix-index-database.nixosModules.default
          ];
        };

        wapol = nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };

          modules = [
            ./hosts/wapol/configuration.nix
          ];
        };
      };

      templates = {
        default = {
          path = ./templates/default;
          description = "useful flake template";
        };
      };

      packages = eachSystem (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
        in
        rec {
          neovim = pkgs.callPackage ./packages/neovim { };
          emacs = pkgs.callPackage ./packages/emacs { };
          quickshell = pkgs.callPackage ./packages/quickshell { };
          bash = pkgs.callPackage ./packages/bash { };
          kitty = pkgs.callPackage ./packages/kitty { inherit bash; };
          niri = pkgs.callPackage ./packages/niri { };
          claude = pkgs.callPackage ./packages/claude { inherit nixpkgs; };
          codex = pkgs.callPackage ./packages/codex { inherit nixpkgs; };
        }
      );

      devShells = eachSystem (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              nixfmt
            ];
          };
        }
      );
    };
}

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

      packages.x86_64-linux =
      let
        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
      in
      rec {
        neovim     = pkgs.callPackage ./packages/neovim      { };
        emacs      = pkgs.callPackage ./packages/emacs       { };
        quickshell = pkgs.callPackage ./packages/quickshell  { };
        bash       = pkgs.callPackage ./packages/bash        { };
        kitty      = pkgs.callPackage ./packages/kitty       { inherit bash; };
        niri       = pkgs.callPackage ./packages/niri        { };
        claude     = pkgs.callPackage ./packages/claude      { };
        codex      = pkgs.callPackage ./packages/codex       { };
      };

      templates = {
        default = {
          path = ./templates/default;
          description = "useful flake template";
        };
      };

      devShells.x86_64-linux.default =
        let
          pkgs = import nixpkgs { system = "x86_64-linux"; };
        in
        pkgs.mkShell {
          packages = with pkgs; [
            nixfmt
          ];
        };
    };
}

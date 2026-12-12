{
  description = "NixOS configuration with GNU Stow dotfiles";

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
      packages.x86_64-linux.ov5693-surface =
        self.nixosConfigurations.buggy.config.system.build.ov5693-surface;

      checks.x86_64-linux =
        let
          host = self.nixosConfigurations.buggy;
          camera = self.packages.x86_64-linux.ov5693-surface;
        in
        {
          ov5693-surface = camera;
          ov5693-surface-source = camera.patchedSource;
          ov5693-surface-precedence =
            host.pkgs.runCommand "ov5693-surface-precedence"
              {
                nativeBuildInputs = [ host.pkgs.kmod ];
              }
              ''
                module=$(modinfo -b ${host.config.system.modulesTree} -k ${camera.modDirVersion} -F filename ov5693)
                test "$(readlink -f "$module")" = '${camera}/lib/modules/${camera.modDirVersion}/updates/ov5693.ko'
                touch "$out"
              '';
        };

      templates = {
        default = {
          path = ./templates/default;
          description = "useful flake template";
        };
      };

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
    };
}

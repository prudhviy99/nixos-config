{
  description = "Prudhvi's NixOS — minimal Kanagawa Hyprland";

  inputs = {
    # Stable release branch for the base system. Fast-moving AI tooling is
    # pulled from unstable through modules/overlays.nix instead.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Build-time theming for GTK/Qt/cursor/console (Kanagawa)
    stylix = {
      url = "github:nix-community/stylix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Codex ships faster than nixpkgs; this flake tracks upstream releases.
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
  };

  outputs = { self, nixpkgs, home-manager, stylix, ... }@inputs:
    let
      system = "x86_64-linux";

      # Every host shares the same module stack; only ./hosts/<name> differs.
      # The flake output name must match networking.hostName so `nh os switch`
      # and the `rebuild` alias pick the right machine automatically.
      mkHost = host: nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/${host}
          ./modules
          stylix.nixosModules.stylix
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              # Move pre-existing dotfiles aside instead of failing activation.
              backupFileExtension = "hm-bak";
              extraSpecialArgs = { inherit inputs; };
              users.fedal = import ./home;
            };
          }
        ];
      };

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [ (import ./pkgs) ];
      };
    in
    {
      nixosConfigurations = nixpkgs.lib.genAttrs [ "t14s" "t14g3" "t14g3p" "desktop" ] mkHost;

      # Locally packaged apps, buildable on their own:  nix build .#claude-desktop
      packages.${system} = {
        inherit (pkgs) claude-desktop grok-bot;
      };

      formatter.${system} = pkgs.nixfmt;
    };
}

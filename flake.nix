{
  description = "macOS Sequoia-inspired desktop shell and theme for NixOS KDE Plasma";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    apple-fonts = {
      url = "git+https://github.com/Lyndeno/apple-fonts.nix?shallow=1";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      mkPreview =
        system: extraModules:
        nixpkgs.lib.nixosSystem {
          modules = [
            { nixpkgs.hostPlatform = system; }
            inputs.self.nixosModules.sequoia
            ./preview
          ]
          ++ extraModules;
        };
    in
    {
      nixosModules = {
        default = inputs.self.nixosModules.sequoia;
        sequoia = import ./. { inherit (inputs) apple-fonts plasma-manager; };
        sequoiaTheme = import ./theme.nix { inherit (inputs) apple-fonts plasma-manager; };
        sequoiaShell = import ./nixos/quickshell.nix;
        previewVm = import ./preview/vm.nix;
      };

      packages = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          plasmaPreview = mkPreview system [ ];
          plasmaPreviewHeadless = mkPreview system [ { preview.headless = true; } ];
        in
        {
          plasma-preview = pkgs.callPackage ./preview/runner.nix {
            vm = plasmaPreview.config.system.build.vm;
          };
          plasma-preview-shot = pkgs.callPackage ./preview/shot.nix {
            vm = plasmaPreviewHeadless.config.system.build.vm;
          };
          make-icon = pkgs.callPackage ./packages/sequoia-icons/make-icon.nix {
            fontPath = "${inputs.apple-fonts.packages.${system}.sf-pro}/share/fonts";
          };
          fetch-macosicon = pkgs.callPackage ./packages/sequoia-icons/fetch-macosicon-cli.nix { };
          mactahoe-icon-theme = pkgs.callPackage ./packages/mactahoe-icon-theme { };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          plasmaPreview = mkPreview system [ ];
          shellConfig = plasmaPreview.config.environment.etc."xdg/quickshell/sequoia-shell".source;
          fromSystem =
            name:
            pkgs.lib.findFirst (
              p: pkgs.lib.getName p == name
            ) (throw name) plasmaPreview.config.environment.systemPackages;
        in
        import ./checks {
          inherit pkgs shellConfig;
          plasmaDesktop = plasmaPreview.pkgs.kdePackages.plasma-desktop;
          sequoiaTheme = fromSystem "sequoia-theme";
          sequoiaSddm = pkgs.callPackage ./packages/sequoia-sddm {
            inherit (fromSystem "sequoia-theme") sessionArtwork;
          };
          sequoiaGreeter = fromSystem "sequoia-greeter";
        }
        // {
          wayland-integration = import ./checks/wayland-integration.nix {
            inherit inputs pkgs shellConfig;
          };
          greeter-integration = import ./checks/greeter-integration.nix {
            inherit inputs pkgs;
          };
          telegram-theme = pkgs.callPackage ./apps/telegram/check.nix { };
          sequoia-icons = pkgs.callPackage ./packages/sequoia-icons/check.nix { };
        }
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}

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
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      previewModules = [
        inputs.self.nixosModules.sequoia
        ./preview
      ];
      plasmaPreview = nixpkgs.lib.nixosSystem { modules = previewModules; };
      plasmaPreviewHeadless = nixpkgs.lib.nixosSystem {
        modules = previewModules ++ [ { preview.headless = true; } ];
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

      packages.${system} = {
        plasma-preview = pkgs.callPackage ./preview/runner.nix {
          vm = plasmaPreview.config.system.build.vm;
        };
        plasma-preview-shot = pkgs.callPackage ./preview/shot.nix {
          vm = plasmaPreviewHeadless.config.system.build.vm;
        };
      };

      checks.${system} =
        let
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
          sequoiaSddm = fromSystem "sequoia-sddm";
        }
        // {
          wayland-integration = import ./checks/wayland-integration.nix {
            inherit inputs pkgs shellConfig;
          };
          telegram-theme = pkgs.callPackage ./apps/telegram/check.nix { };
        };

      formatter.${system} = pkgs.nixfmt;
    };
}

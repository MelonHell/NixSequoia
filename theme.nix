{ apple-fonts, plasma-manager }:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  appearance = import ./appearance.nix {
    inherit lib;
    theme = config.sequoia.theme;
  };
  sequoiaTheme = pkgs.callPackage ./packages/sequoia-theme {
    inherit appearance;
    customWallpaper = config.sequoia.wallpaper;
  };
in
{
  imports = [
    ./apps/firefox
    ./nixos/dolphin.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
  ];

  options.sequoia = {
    theme = lib.mkOption {
      type = lib.types.enum [
        "dark"
        "light"
      ];
      default = "dark";
      description = "Color scheme for NixSequoia shell, Plasma, Kvantum, GTK, and themed apps.";
    };
    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Optional custom wallpaper path overriding the default Sequoia wallpaper.";
    };
    sddm.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to enable and configure the Sequoia SDDM login screen theme.";
    };
    lockscreen.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to patch Plasma's lock screen with the Sequoia lock screen theme.";
    };
    apps = {
      firefox.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to apply the Sequoia theme to Firefox when programs.firefox.enable is true.";
      };
      dolphin.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to install the Sequoia-patched Dolphin file manager and Places styling.";
      };
      telegram.enable = lib.mkEnableOption "the Sequoia theme for AyuGram Telegram";
    };
  };

  config = {
    _module.args.sequoiaAppearance = appearance;
    environment.systemPackages = lib.optional config.sequoia.apps.telegram.enable (
      pkgs.callPackage ./apps/telegram/theme.nix { inherit appearance; }
    );
    nixpkgs.overlays = lib.optional config.sequoia.lockscreen.enable (
      final: prev: {
        kdePackages = prev.kdePackages.overrideScope (
          _: kprev: {
            plasma-desktop = final.callPackage ./packages/plasma-desktop {
              inherit (kprev) plasma-desktop;
            };
          }
        );
      }
    );
  }
  // lib.optionalAttrs (options ? home-manager) {
    home-manager.sharedModules = [
      plasma-manager.homeModules.plasma-manager
      (import ./home { inherit sequoiaTheme; })
    ];
  };
}

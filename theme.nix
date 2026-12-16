{ apple-fonts, plasma-manager }:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  appearance = import ./appearance.nix { inherit lib; };
  sequoiaTheme = pkgs.callPackage ./packages/sequoia-theme { inherit appearance; };
in
{
  imports = [
    ./apps/firefox
    ./nixos/dolphin.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
  ];

  options.sequoia.apps.telegram.enable = lib.mkEnableOption "the Sequoia theme for AyuGram Telegram";

  config = {
    _module.args.sequoiaAppearance = appearance;
    environment.systemPackages = lib.optional config.sequoia.apps.telegram.enable (
      pkgs.callPackage ./apps/telegram/theme.nix { inherit appearance; }
    );
    nixpkgs.overlays = [
      (final: prev: {
        kdePackages = prev.kdePackages.overrideScope (
          _: kprev: {
            plasma-desktop = final.callPackage ./packages/plasma-desktop {
              inherit (kprev) plasma-desktop;
            };
          }
        );
      })
    ];
  }
  // lib.optionalAttrs (options ? home-manager) {
    home-manager.sharedModules = [
      plasma-manager.homeModules.plasma-manager
      (import ./home { inherit sequoiaTheme; })
    ];
  };
}

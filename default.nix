{ apple-fonts, plasma-manager }:
{ config, lib, ... }:
{
  imports = [
    (import ./theme.nix { inherit apple-fonts plasma-manager; })
    ./nixos/quickshell.nix
  ];

  services.desktopManager.plasma6.enable = true;
  services.displayManager.sddm.enable = lib.mkIf (
    config.sequoia.greeter == "sddm" || config.sequoia.sddm.enable
  ) (lib.mkDefault true);
}

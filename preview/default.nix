{ lib, ... }:

{
  imports = [
    ./vm.nix
    ./shell-dev.nix
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "apple_cursor";
  networking.networkmanager.enable = true;
  users.users.preview = {
    isNormalUser = true;
    initialPassword = "preview";
  };

  environment.etc."xdg/kscreenlockerrc".text = ''
    [Daemon]
    Autolock=false
    LockOnResume=false
  '';

  system.stateVersion = "26.11";
}

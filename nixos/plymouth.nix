{
  config,
  lib,
  pkgs,
  ...
}:

let
  sequoiaPlymouth = pkgs.callPackage ../packages/sequoia-plymouth { };
in
{
  config = lib.mkIf config.sequoia.plymouth.enable {
    boot.plymouth = {
      enable = lib.mkDefault true;
      theme = lib.mkOverride 900 "sequoia";
      themePackages = [ sequoiaPlymouth ];
    };

    boot.consoleLogLevel = lib.mkDefault 3;
    boot.kernelParams = [
      "quiet"
      "udev.log_level=3"
      "rd.systemd.show_status=auto"
    ];
  };
}

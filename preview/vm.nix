{
  config,
  lib,
  pkgs,
  ...
}:

let
  headless = config.preview.headless;
  actions = pkgs.writeShellApplication {
    name = "plasma-preview-actions";
    runtimeInputs = [
      pkgs.systemd
      pkgs.coreutils
      pkgs.kdePackages.libkscreen
      pkgs.kdotool
      pkgs.libnotify
      pkgs.quickshell
      (pkgs.callPackage ../packages/sequoia-dolphin { })
    ];
    text = ''
      exec ${lib.getExe pkgs.python3} ${./actions.py}
    '';
  };
in
{
  options.preview = {
    headless = lib.mkEnableOption "the two-output screenshot VM";
    user = lib.mkOption {
      type = lib.types.str;
      default = "preview";
      description = "User account for automatic login in the preview VM.";
    };
  };

  config.virtualisation.vmVariant = {
    networking.hostName = lib.mkVMOverride "plasma-preview";
    sequoia.plymouth.enable = lib.mkVMOverride false;
    services.displayManager = {
      defaultSession = "plasma";
      autoLogin = {
        enable = true;
        user = config.preview.user;
      };
    };

    systemd.user.services.preview-pointer = lib.mkIf (!headless) {
      description = "Map QEMU pointer coordinates to each preview screen";
      after = [ "plasma-plasmashell.service" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      partOf = [ "graphical-session.target" ];
      path = [ pkgs.systemd ];
      serviceConfig = {
        ExecStart = "${pkgs.python3.withPackages (ps: [ ps.pyqt6 ])}/bin/python3 ${./preview-pointer.py}";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    systemd.user.services.preview-actions = lib.mkIf headless {
      description = "Run fixed screenshot actions in the preview session";
      after = [ "plasma-plasmashell.service" ];
      wantedBy = [ "plasma-workspace-wayland.target" ];
      partOf = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = lib.getExe actions;
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    # Nothing on the host marks the second head connected in the headless VM.
    boot.kernelParams = lib.optionals headless [
      "video=Virtual-1:1280x800e"
      "video=Virtual-2:1280x800e"
    ];

    virtualisation = {
      cores = 4;
      memorySize = 6144;
      qemu.options = [
        "-vga none"
        "-parallel none"
      ]
      ++ (
        if headless then
          [
            "-device virtio-vga,id=preview-gpu,max_outputs=2"
            # Without this the default tablet is not bound to the GPU and QMP pointer events are dropped.
            "-global usb-tablet.display=preview-gpu"
            "-display none"
          ]
        else
          [
            # GTK activates the second output when its tab is first shown.
            "-device virtio-vga-gl,id=preview-gpu,max_outputs=2"
            "-global usb-tablet.display=preview-gpu"
            "-device virtio-tablet-pci,display=preview-gpu,head=1"
            "-display gtk,gl=on,zoom-to-fit=on,show-tabs=on"
          ]
      );
    };
  };
}

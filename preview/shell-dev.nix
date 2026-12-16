{
  config,
  lib,
  pkgs,
  ...
}:

let
  directory = "/run/sequoia-preview";
  source = "/tmp/shared/quickshell";
  packaged = pkgs.callPackage ../nixos/shell-tree.nix { };
  sync = pkgs.writeShellApplication {
    name = "sync-quickshell";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.rsync
      pkgs.qt6.qtshadertools
    ];
    text = builtins.readFile ../nixos/quickshell-assets.sh;
  };
  watch = pkgs.writeShellApplication {
    name = "sequoia-shell-dev-sync";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      active=${directory}/active
      live=${directory}/quickshell
      source=${source}
      activate_tree() {
        rm -rf -- "$live"
        cp -r --no-preserve=mode ${packaged} "$live"
        ${lib.getExe sync} "$source" "$live" >/dev/null || echo "Initial shader compilation failed"
        ln -sfnT "$live" "$active"
      }

      if [[ -f "$source/shell.qml" ]]; then
        activate_tree
      else
        ln -sfnT ${packaged} "$active"
      fi
      systemd-notify --ready

      # Host-side changes on the shared mount do not deliver guest inotify events.
      while sleep 0.4; do
        [[ -f "$source/shell.qml" ]] || continue
        if [[ $(readlink "$active") != "$live" ]]; then
          activate_tree
          systemctl --user --no-block restart sequoia-shell.service
        else
          changed=$(${lib.getExe sync} "$source" "$live") || echo "Shader compilation failed"
          if [[ "$changed" == shaders ]]; then
            echo "Shader changed, restarting Quickshell"
            systemctl --user --no-block restart sequoia-shell.service
          fi
        fi
      done
    '';
  };
in
{
  virtualisation.vmVariant = {
    systemd.tmpfiles.rules = [ "d ${directory} 0755 ${config.preview.user} users -" ];
    virtualisation.sharedDirectories.shared.writable = lib.mkForce false;
    environment.etc."xdg/quickshell/sequoia-shell".source = lib.mkForce "${directory}/active";

    systemd.user.services.sequoia-shell = {
      requires = [ "sequoia-shell-dev-sync.service" ];
      after = [ "sequoia-shell-dev-sync.service" ];
      environment.QS_DISABLE_FILE_WATCHER = lib.mkForce null;
    };

    systemd.user.services.sequoia-shell-dev-sync = {
      description = "Mirror Quickshell sources into the preview";
      partOf = [ "graphical-session.target" ];
      serviceConfig = {
        Type = "notify";
        NotifyAccess = "all";
        ExecStart = lib.getExe watch;
        Restart = "on-failure";
        RestartSec = "2s";
      };
    };
  };
}

{ sequoiaTheme }:
{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  useGreetd = config.sequoia.greeter == "greetd";
  xkb = config.services.xserver.xkb;

  plasmaCommand = [
    "${pkgs.kdePackages.plasma-workspace}/libexec/plasma-dbus-run-session-if-needed"
    "${pkgs.kdePackages.plasma-workspace}/bin/startplasma-wayland"
  ];
  plasmaEnv = [
    "XDG_SESSION_TYPE=wayland"
    "XDG_CURRENT_DESKTOP=KDE"
    "XDG_SESSION_DESKTOP=KDE"
    "DESKTOP_SESSION=plasma"
  ];

  normalUsers = lib.mapAttrsToList (name: user: {
    inherit name;
    fullName = if user.description != "" then user.description else name;
    avatar = "";
  }) (lib.filterAttrs (_: user: user.isNormalUser) config.users.users);

  greeterConfigJson = pkgs.writeText "sequoia-greeter.json" (
    builtins.toJSON {
      sessions = [
        {
          name = "Plasma (Wayland)";
          command = plasmaCommand;
          env = plasmaEnv;
        }
      ];
      users = normalUsers;
    }
  );

  greeter = pkgs.callPackage ../packages/sequoia-greeter {
    inherit (sequoiaTheme) sessionArtwork;
    cursorTheme = sequoiaTheme.cursorTheme;
    cursorSize = sequoiaAppearance.metrics.cursorSize;
    xkbLayout = xkb.layout or "us";
    xkbOptions = xkb.options or "";
    xkbVariant = xkb.variant or "";
  };

  autoLoginSession = pkgs.writeShellScript "sequoia-autologin-plasma" ''
    export XDG_SESSION_TYPE=wayland
    export XDG_CURRENT_DESKTOP=KDE
    export XDG_SESSION_DESKTOP=KDE
    export DESKTOP_SESSION=plasma
    exec ${lib.escapeShellArgs plasmaCommand}
  '';
in
lib.mkIf useGreetd {
  environment.systemPackages = [ greeter ];

  environment.etc."sequoia/greeter.json".source = greeterConfigJson;

  services.accounts-daemon.enable = lib.mkDefault true;

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${greeter}/bin/sequoia-greeter-session";
        user = "greeter";
      };
    }
    // lib.optionalAttrs config.services.displayManager.autoLogin.enable {
      initial_session = {
        user = config.services.displayManager.autoLogin.user;
        command = toString autoLoginSession;
      };
    };
  };

  # Unlock KWallet automatically on login (greetd opens PAM before XDG_SESSION_TYPE is set, so forceRun is needed).
  # Disable fprintAuth on greetd: like macOS Login Window after boot, login requires the password (also needed for KWallet)
  # and avoids blocking for 30s waiting on fprintd after the user already typed their password.
  security.pam.services.greetd = {
    fprintAuth = lib.mkDefault false;
    kwallet = {
      enable = lib.mkDefault true;
      forceRun = lib.mkDefault true;
    };
  };

  # Allow the local greeter seat to suspend, reboot, or shut down without a password prompt.
  security.polkit.extraConfig = lib.mkAfter ''
    polkit.addRule(function(action, subject) {
      if (subject.user == "greeter" && subject.local && subject.active) {
        if (action.id == "org.freedesktop.login1.power-off" ||
            action.id == "org.freedesktop.login1.power-off-multiple-sessions" ||
            action.id == "org.freedesktop.login1.reboot" ||
            action.id == "org.freedesktop.login1.reboot-multiple-sessions" ||
            action.id == "org.freedesktop.login1.suspend" ||
            action.id == "org.freedesktop.login1.suspend-multiple-sessions") {
          return polkit.Result.YES;
        }
      }
    });
  '';

  systemd.tmpfiles.rules = [
    "d '/var/cache/sequoia-greeter' 0750 greeter greeter - -"
  ];
}

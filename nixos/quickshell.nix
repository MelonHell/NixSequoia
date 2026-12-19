{
  config,
  lib,
  pkgs,
  ...
}:

let
  shellPython = pkgs.python3.withPackages (ps: [ ps.dbus-next ]);
  shellHelpers = ../helpers;
  shellHelper =
    name: script:
    pkgs.writeShellScriptBin name ''
      exec ${shellPython}/bin/python3 ${shellHelpers}/${script} "$@"
    '';
  useSequoiaDolphin = lib.attrByPath [ "sequoia" "apps" "dolphin" "enable" ] true config;
  dolphin =
    if useSequoiaDolphin then
      pkgs.callPackage ../packages/sequoia-dolphin { }
    else
      pkgs.kdePackages.dolphin;
  sequoiaThemeName = lib.attrByPath [ "sequoia" "theme" ] "dark" config;
  enablePlasmashell = lib.attrByPath [ "sequoia" "plasmashell" "enable" ] false config;
  launcher = pkgs.callPackage ../packages/application-launcher { inherit dolphin; };
  material = pkgs.callPackage ../packages/shell-material { };
  helpers = [
    (shellHelper "shell-appmenu" "appmenu.py")
    (pkgs.writeShellScriptBin "shell-clipboard" ''
      export PATH="${lib.makeBinPath [ pkgs.wl-clipboard ]}:$PATH"
      exec ${shellPython}/bin/python3 ${shellHelpers}/clipboard.py "$@"
    '')
    (shellHelper "shell-keep-awake" "keep-awake.py")
    (shellHelper "shell-removable-devices" "removable-devices.py")
    (shellHelper "shell-system-controls" "system-controls.py")
    (pkgs.writeShellScriptBin "shell-system-info" ''
      export PATH="${lib.makeBinPath [ pkgs.pciutils ]}:$PATH"
      exec ${shellPython}/bin/python3 ${shellHelpers}/system-info.py "$@"
    '')
    (shellHelper "shell-system-state" "system-state.py")
    (shellHelper "shell-polkit-agent" "polkit-agent.py")
    (shellHelper "dock-indicators" "indicators.py")
  ];
  shellTree = pkgs.callPackage ./shell-tree.nix { };
  shellConfig = "/etc/xdg/quickshell/sequoia-shell";
  qs = pkgs.runCommand "qs-with-tools" { nativeBuildInputs = [ pkgs.makeBinaryWrapper ]; } ''
    makeWrapper ${pkgs.quickshell}/bin/qs "$out/bin/qs" \
      --suffix PATH : ${lib.makeBinPath ([ pkgs.pipewire ] ++ helpers)} \
      --prefix QML2_IMPORT_PATH : ${launcher}/lib/qt-6/qml:${material}/lib/qt-6/qml \
      --prefix XDG_DATA_DIRS : /etc/sequoia/icons/share
  '';
  # The old id stays: kglobalaccel keeps the shortcut under it, and a new id would leave Meta bound to the stale entry.
  spotlightDesktopId = "org.melonhell.new-ui-spotlight.desktop";
  spotlightEntry = pkgs.writeTextDir "share/kglobalaccel/${spotlightDesktopId}" ''
    [Desktop Entry]
    Type=Application
    Name=Spotlight
    Exec=${pkgs.quickshell}/bin/qs ipc -p ${shellConfig} --any-display call spotlight toggleApps
    Icon=system-search
    StartupNotify=false
    X-KDE-Shortcuts=Meta
  '';
in
{
  environment.systemPackages = [
    launcher
    material
    spotlightEntry
    pkgs.quickshell
  ]
  ++ helpers;

  environment.etc."xdg/quickshell/sequoia-shell".source = shellTree;

  # Replace KDE's Breeze Polkit dialog with Quickshell's native Sequoia Polkit agent.
  systemd.user.services.plasma-polkit-agent.enable = false;

  # Disable plasmashell by default; Quickshell natively provides wallpaper, dock, bar, notifications, and clipboard.
  systemd.user.services.plasma-plasmashell.enable = lib.mkIf (!enablePlasmashell) false;

  systemd.user.services.sequoia-shell = {
    description = "Quickshell desktop shell";
    environment = {
      # Release the shell's D-Bus names and helpers before relaunch.
      QS_DISABLE_CRASH_HANDLER = "1";
      # Keep rendering and Wayland popup handling on the same thread.
      QSG_RENDER_LOOP = "basic";
      QS_DISABLE_FILE_WATCHER = "1";
      SEQUOIA_THEME = sequoiaThemeName;
      SEQUOIA_DESKTOP = if enablePlasmashell then "0" else "1";
    }
    // lib.optionalAttrs (config.environment.etc ? "sequoia/session") {
      SEQUOIA_WALLPAPER = "/etc/sequoia/session/wallpaper.png";
    };
    # KDE resolves launchers with TryExec against the graphical session's PATH.
    enableDefaultPath = false;
    partOf = [ "graphical-session.target" ];
    after = [
      (if enablePlasmashell then "plasma-plasmashell.service" else "plasma-kwin_wayland.service")
    ];
    wantedBy = [ "plasma-workspace-wayland.target" ];
    restartTriggers = [
      shellTree
      launcher
      material
    ]
    ++ lib.optional (
      config.environment.etc ? "sequoia/icons/share"
    ) config.environment.etc."sequoia/icons/share".source
    ++ lib.optional (
      config.environment.etc ? "sequoia/session"
    ) config.environment.etc."sequoia/session".source;
    unitConfig = {
      StartLimitIntervalSec = 60;
      StartLimitBurst = 5;
    };
    serviceConfig = {
      ExecStart = "${qs}/bin/qs -p ${shellConfig}";
      Restart = "on-failure";
      RestartSec = "2s";
    };
  };

  systemd.user.services.sequoia-shell-spotlight-shortcut = {
    description = "Migrate the initial Spotlight keyboard shortcut";
    partOf = [ "graphical-session.target" ];
    after = [
      "plasma-kglobalaccel.service"
    ]
    ++ lib.optional enablePlasmashell "plasma-plasmashell.service";
    wantedBy = [ "plasma-workspace-wayland.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${shellPython}/bin/python3 ${./spotlight-shortcut.py} ${spotlightDesktopId}${
        lib.optionalString (!enablePlasmashell) " --no-plasmashell"
      }";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
}

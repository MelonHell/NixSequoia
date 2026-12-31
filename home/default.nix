{ sequoiaTheme }:
{
  lib,
  pkgs,
  osConfig ? null,
  ...
}:

let
  gtk4UserConfig = "${sequoiaTheme.gtkTheme}/share/sequoia/gtk-4.0";
  iconsShare =
    if osConfig != null && osConfig.environment.etc ? "sequoia/icons/share" then
      osConfig.environment.etc."sequoia/icons/share".source
    else
      null;
in
{
  programs.plasma = {
    enable = true;
    fonts = sequoiaTheme.fonts;
    workspace = {
      theme = sequoiaTheme.plasmaStyle;
      inherit (sequoiaTheme) iconTheme;
      cursor.theme = sequoiaTheme.cursorTheme;
      colorScheme = sequoiaTheme.colorScheme;
      splashScreen = {
        engine = "none";
        theme = "None";
      };
      widgetStyle = sequoiaTheme.widgetStyle;
      windowDecorations = sequoiaTheme.decoration.windowDecoration;
    };
    kscreenlocker.appearance.wallpaper = toString sequoiaTheme.wallpaper;

    kwin.borderlessMaximizedWindows = false;
    configFile = sequoiaTheme.kdeSettings.user;
  };

  # libadwaita uses its own GTK theme but still loads the user's CSS.
  xdg.configFile = {
    "gtk-4.0/gtk.css".source = "${gtk4UserConfig}/gtk.css";
    "gtk-4.0/buttons".source = "${gtk4UserConfig}/buttons";
  };

  # Expose the overlay icon theme in ~/.local/share/icons ($XDG_DATA_HOME/icons) so KDE,
  # Dolphin, GTK, and Quickshell resolve Sequoia-Icons immediately after nixos-rebuild switch
  # without waiting for a relogin to refresh XDG_DATA_DIRS.
  xdg.dataFile = lib.optionalAttrs (iconsShare != null) {
    "icons/${sequoiaTheme.iconTheme}".source = "${iconsShare}/icons/${sequoiaTheme.iconTheme}";
  };

  # Drop stale KDE icon cache and notify running KWin/Plasma apps when icons or kdeglobals update.
  home.activation.reloadSequoiaIcons = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    $DRY_RUN_CMD rm -f "$HOME/.cache/icon-cache.kcache"
    bus="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"
    if [ -z "''${DRY_RUN:-}" ] && [ -S "/run/user/$(id -u)/bus" ]; then
      DBUS_SESSION_BUS_ADDRESS="$bus" ${pkgs.systemd}/bin/busctl --user emit /kdeglobals org.kde.kconfig.notify ConfigChanged "a{saay}" 1 "Icons" 1 5 84 104 101 109 101 >/dev/null 2>&1 || true
      DBUS_SESSION_BUS_ADDRESS="$bus" ${pkgs.dbus}/bin/dbus-send --session --type=signal /KGlobalSettings org.kde.KGlobalSettings.notifyChange int32:4 int32:0 >/dev/null 2>&1 || true
      for g in 0 1 2 3 4 5; do
        DBUS_SESSION_BUS_ADDRESS="$bus" ${pkgs.dbus}/bin/dbus-send --session --type=signal /KIconLoader org.kde.KIconLoader.iconChanged "int32:$g" >/dev/null 2>&1 || true
      done
      DBUS_SESSION_BUS_ADDRESS="$bus" ${pkgs.dbus}/bin/dbus-send --session --type=method_call --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
    fi
  '';

  dconf.settings = sequoiaTheme.gtkDconfSettings;
}

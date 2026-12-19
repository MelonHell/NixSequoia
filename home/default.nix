{ sequoiaTheme }:
{
  lib,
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

  dconf.settings = sequoiaTheme.gtkDconfSettings;
}

{ sequoiaTheme }:
{ ... }:

let
  gtk4UserConfig = "${sequoiaTheme.gtkTheme}/share/sequoia/gtk-4.0";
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
      splashScreen.theme = sequoiaTheme.lookAndFeelId;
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

  dconf.settings = sequoiaTheme.gtkDconfSettings;
}

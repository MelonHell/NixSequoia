# Plasma Manager applies the workspace theme at login so existing user colors
# cannot shadow the system palette.
{
  appearance,
  colorScheme,
  cursorTheme,
  decoration,
  gtkSettings,
  iconTheme,
  kvantumTheme,
  lib,
  lookAndFeelId,
  plasmaStyle,
  wallpaper,
  widgetStyle,
}:

let
  windowFrame = import ./window-frame.nix { inherit appearance; };
  blur = appearance.metrics.blur;

  # Written both to /etc/xdg and to the user's config.
  shared = lib.recursiveUpdate {
    kwinrc = {
      "org.kde.kdecoration2" = decoration.windowDecoration // {
        BorderSize = "Tiny";
      };
      Effect-blur = {
        BlurStrength = blur.strength;
        Saturation = blur.saturation;
        NoiseStrength = blur.noise;
      };
      TabBox = {
        LayoutName = "sequoia";
        HighlightWindows = false;
        ShowTabBox = true;
      };
    };
    kdeglobals = {
      KDE = {
        LookAndFeelPackage = lookAndFeelId;
        AutomaticLookAndFeel = false;
        inherit widgetStyle;
      };
      Icons.Theme = iconTheme;
    };
    ksplashrc.KSplash = {
      Engine = "none";
      Theme = "None";
    };
    # Our native PowerDialog already asks for confirmation; never show KDE's fullscreen logout greeter.
    ksmserverrc.General.confirmLogout = false;
    "Kvantum/kvantum.kvconfig".General.theme = kvantumTheme;
    # KDE also writes the GTK files, so plasma-manager only merges our keys.
    "gtk-3.0/settings.ini".Settings = gtkSettings;
    "gtk-4.0/settings.ini".Settings = gtkSettings;
    # Plasma's packaged defaults take precedence over /etc/xdg.
    plasmanotifyrc."Applications/@other".ShowInHistory = true;
    # Disable Plasma's built-in Breeze OSD so Sequoia's OSD handles volume/brightness/layout.
    plasmarc.OSD.Enabled = false;
  } windowFrame;

  # System defaults only: plasma-apply-* or the screen locker module own these in the user's config.
  systemOnly = {
    kwinrc.Plugins = {
      blurEnabled = true;
      magiclampEnabled = true;
      squashEnabled = false;
    };
    kdeglobals = {
      General.ColorScheme = colorScheme;
    };
    kcminputrc.Mouse.cursorTheme = cursorTheme;
    plasmarc.Theme.name = plasmaStyle;
    kscreenlockerrc = {
      Greeter.WallpaperPlugin = "org.kde.image";
      "Greeter/Wallpaper/org.kde.image/General".Image = toString wallpaper;
    };
  };
in
{
  user = shared;
  system = lib.recursiveUpdate shared systemOnly;
}

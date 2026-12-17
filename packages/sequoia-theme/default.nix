{
  callPackage,
  fetchurl,
  appearance ? import ../../appearance.nix { inherit lib; },
  customWallpaper ? null,
  lib,
  python3,
  replaceVars,
  runCommand,
  writeText,
}:

let
  inherit (appearance) scheme;
  inherit (scheme.palette)
    control
    selection
    state
    surface
    system
    text
    ;
  inherit (scheme.assets)
    colorScheme
    cursorTheme
    iconTheme
    kvantumTheme
    ;
  lookAndFeelId = (builtins.fromJSON (builtins.readFile ./look-and-feel/metadata.json)).KPlugin.Id;
  plasmaStyleSource = ./. + "/${scheme.assets.plasmaStyleDirectory}";
  plasmaStyle =
    (builtins.fromJSON (builtins.readFile (plasmaStyleSource + "/metadata.json"))).KPlugin.Id;
  decoration = callPackage ../sequoia-decoration { inherit appearance; };
  colorForKde =
    color:
    appearance.kconfigRgb color
    + lib.optionalString (
      builtins.stringLength color == 9
    ) ",${toString (appearance.colorAlpha color)}";
  colors = {
    windowBackground = surface.window;
    contentBackground = surface.content;
    secondaryBackground = surface.secondary;
    sidebarBackground = surface.sidebar;
    toolbarBackground = surface.toolbar;
    popoverBackground = surface.popover;
    menuBackground = surface.menu;
    controlBackground = surface.control;
    pressedControlBackground = surface.pressedControl;
    hoveredControlBackground = appearance.composite state.hover surface.control;
    controlAccent = control.accent;
    accentFill = control.accentFill;
    activeSelectionBackground = selection.activeBackground;
    inactiveSelectionBackground = selection.inactiveBackground;
    selectionForeground = selection.foreground;
    label = text.label;
    secondaryLabel = text.secondaryLabel;
    tertiaryLabel = text.tertiaryLabel;
    # Plasma's inactive palette processing discards alpha even with TintFactor=0.
    inactiveToolbarLabel = appearance.composite text.secondaryLabel surface.secondary;
    inactiveToolbarSecondaryLabel = appearance.composite text.tertiaryLabel surface.secondary;
    inactiveSelectionLabel = appearance.composite text.label selection.inactiveBackground;
    placeholder = text.placeholder;
    documentText = text.document;
    link = text.link;
    visitedLink = text.visitedLink;
    success = system.green;
    warning = system.orange;
    error = system.red;
    separator = state.separator;
    hoverOverlay = state.hover;
    pressedOverlay = state.pressed;
  };
  paletteSettings = import ./color-schemes/palette.nix {
    inherit colorScheme;
    colors = lib.mapAttrs (_: colorForKde) colors;
  };
  toKConfig = lib.generators.toINI { mkSectionName = lib.id; };
  palette = writeText "sequoia.colors" (toKConfig paletteSettings);
  regularFont = {
    family = appearance.fonts.text;
    pointSize = appearance.fonts.regularPointSize;
  };
  fonts = {
    general = regularFont;
    menu = regularFont;
    toolbar = regularFont;
    small = regularFont // {
      pointSize = appearance.fonts.smallPointSize;
    };
    fixedWidth = regularFont // {
      family = appearance.fonts.mono;
      fixedPitch = true;
    };
    windowTitle = {
      family = appearance.fonts.display;
      pixelSize = appearance.fonts.titlePixelSize;
      weight = "bold";
    };
  };
  gtkTheme = callPackage ../sequoia-gtk { inherit appearance; };
  gtkSettings = {
    gtk-theme-name = gtkTheme.themeName;
    gtk-icon-theme-name = iconTheme;
    gtk-cursor-theme-name = cursorTheme;
    gtk-decoration-layout = ":minimize,maximize,close";
    gtk-font-name = "${fonts.general.family} ${toString fonts.general.pointSize}";
    gtk-application-prefer-dark-theme = scheme.dark;
  };
  gtkDconfSettings = {
    "org/gnome/desktop/interface" = {
      color-scheme = if scheme.dark then "prefer-dark" else "prefer-light";
      cursor-theme = gtkSettings.gtk-cursor-theme-name;
      gtk-theme = gtkSettings.gtk-theme-name;
      icon-theme = gtkSettings.gtk-icon-theme-name;
      font-name = gtkSettings.gtk-font-name;
      monospace-font-name = "${fonts.fixedWidth.family} ${toString fonts.fixedWidth.pointSize}";
    };
    "org/gnome/desktop/wm/preferences".button-layout = gtkSettings.gtk-decoration-layout;
  };
  # QFont::fromString accepts the comma-separated Qt 6 font description.
  fontToString =
    {
      family,
      pointSize ? -1,
      pixelSize ? -1,
      weight ? "normal",
      fixedPitch ? false,
    }:
    let
      qtWeight =
        {
          normal = 400;
          bold = 700;
        }
        .${weight};
    in
    "${family},${toString pointSize},${toString pixelSize},5,${toString qtWeight},0,0,0,${
      if fixedPitch then "1" else "0"
    },0,0,0,0,0,0,1";
  fontSettings = {
    General = {
      font = fontToString fonts.general;
      fixed = fontToString fonts.fixedWidth;
      smallestReadableFont = fontToString fonts.small;
      toolBarFont = fontToString fonts.toolbar;
      menuFont = fontToString fonts.menu;
    };
    WM.activeFont = fontToString fonts.windowTitle;
  };
  kvantumConfig =
    let
      template = ./kvantum/Sequoia.kvconfig;
      parts = builtins.split "@([A-Za-z][A-Za-z0-9]*)@" (builtins.readFile template);
      placeholders = map builtins.head (builtins.filter builtins.isList parts);
      values = lib.mapAttrs (_: color: lib.toLower (appearance.cssColor color)) colors // {
        themeTone = if scheme.dark then "dark" else "light";
        darkTitlebar = lib.boolToString scheme.dark;
      };
    in
    replaceVars template (lib.getAttrs placeholders values);
  kvantumCompatibility = ./kvantum + "/${scheme.assets.kvantumCompatibility}";
  kvantumPalette = writeText "sequoia-kvantum-colors.json" (
    builtins.toJSON (
      lib.concatMapAttrs (name: color: {
        ${name} = lib.toLower (builtins.substring (builtins.stringLength color - 6) 6 color);
        "${name}Opacity" = toString (appearance.colorAlpha color / 255.0);
      }) colors
    )
  );
  widgetStyle = "kvantum";
  wallpaperMetadata = ./. + "/${scheme.assets.wallpaper.metadata}";
  wallpaperId = (builtins.fromJSON (builtins.readFile wallpaperMetadata)).KPlugin.Id;
  defaults = replaceVars ./look-and-feel/contents/defaults {
    inherit
      colorScheme
      cursorTheme
      iconTheme
      lookAndFeelId
      plasmaStyle
      wallpaperId
      widgetStyle
      ;
    decorationLibrary = decoration.windowDecoration.library;
    decorationTheme = decoration.windowDecoration.theme;
  };
  wallpaper =
    if customWallpaper != null then
      customWallpaper
    else
      fetchurl { inherit (scheme.assets.wallpaper) url hash; };
  kdeSettings = import ../../kde-settings.nix {
    inherit
      appearance
      colorScheme
      cursorTheme
      decoration
      gtkSettings
      iconTheme
      kvantumTheme
      lib
      lookAndFeelId
      plasmaStyle
      wallpaper
      widgetStyle
      ;
  };
  kdeglobals = writeText "sequoia-kdeglobals" (
    toKConfig (
      lib.recursiveUpdate (lib.recursiveUpdate paletteSettings fontSettings) kdeSettings.system.kdeglobals
    )
  );
  # The session loads the kit core (design/core.list) from its own directory: SDDM, the lock screen
  # and the splash have no Quickshell and no qs.design module.
  kitCore = lib.filter (line: line != "" && !lib.hasPrefix "#" line) (
    lib.splitString "\n" (builtins.readFile ../../quickshell/design/core.list)
  );
  kitQmldir = lib.filter (line: lib.any (file: lib.hasSuffix " ${file}" line) kitCore) (
    lib.splitString "\n" (builtins.readFile ../../quickshell/design/qmldir)
  );
  kitSource = lib.fileset.toSource {
    root = ../../quickshell/design;
    fileset = lib.fileset.unions (map (file: ../../quickshell/design + "/${file}") kitCore);
  };
  sessionArtwork = runCommand "sequoia-session-artwork" { } ''
    install -Dm644 -t "$out" ${./session}/*.qml
    install -m644 -t "$out" ${kitSource}/*
    cat ${./session/qmldir} ${writeText "sequoia-kit-qmldir" (lib.concatLines kitQmldir)} > "$out/qmldir"
    ln -s ${wallpaper} "$out/wallpaper.png"
  '';
in
runCommand "sequoia-theme"
  {
    nativeBuildInputs = [ python3 ];
    passthru = {
      inherit
        colorScheme
        cursorTheme
        decoration
        fonts
        gtkDconfSettings
        gtkSettings
        gtkTheme
        iconTheme
        kdeglobals
        kdeSettings
        kvantumTheme
        lookAndFeelId
        plasmaStyle
        sessionArtwork
        wallpaper
        widgetStyle
        ;
    };
  }
  ''
    install -Dm644 ${palette} "$out/share/color-schemes/${colorScheme}.colors"
    install -Dm644 ${./kvantum/LICENSE} "$out/share/doc/sequoia-theme/Kvantum-LICENSE"

    kvantum="$out/share/Kvantum/${kvantumTheme}"
    install -Dm644 ${kvantumConfig} "$kvantum/${kvantumTheme}.kvconfig"
    python3 ${./kvantum/generate.py} "$kvantum/${kvantumTheme}.svg" \
      --compatibility ${kvantumCompatibility} --palette ${kvantumPalette}

    python3 -B ${plasmaStyleSource}/generate.py "$out/share/plasma/desktoptheme/${plasmaStyle}"

    install -d "$out/share/plasma/look-and-feel"
    look_and_feel="$out/share/plasma/look-and-feel/${lookAndFeelId}"
    cp -r ${./look-and-feel} "$look_and_feel"
    chmod u+w "$look_and_feel/contents"
    install -m644 ${defaults} "$look_and_feel/contents/defaults"
    chmod u+w "$look_and_feel/contents/splash"
    ln -s ${sessionArtwork} "$look_and_feel/contents/splash/session"
    chmod u+w "$look_and_feel/contents/logout"
    ln -s ${sessionArtwork} "$look_and_feel/contents/logout/session"

    package="$out/share/wallpapers/${wallpaperId}"
    install -Dm644 ${wallpaperMetadata} "$package/metadata.json"
    install -d "$package/contents/images"
    ln -s ${wallpaper} "$package/contents/images/3840x2160.png"
  ''

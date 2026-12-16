{
  colorScheme,
  colors,
}:

let
  standard = normal: alternate: foreground: inactive: {
    BackgroundAlternate = alternate;
    BackgroundNormal = normal;
    DecorationFocus = colors.controlAccent;
    DecorationHover = colors.controlAccent;
    ForegroundActive = colors.link;
    ForegroundInactive = inactive;
    ForegroundLink = colors.link;
    ForegroundNegative = colors.error;
    ForegroundNeutral = colors.warning;
    ForegroundNormal = foreground;
    ForegroundPositive = colors.success;
    ForegroundVisited = colors.visitedLink;
  };
  surface = normal: alternate: standard normal alternate colors.label colors.secondaryLabel;
  popover = surface colors.popoverBackground colors.menuBackground;
  selected =
    background: inactive:
    let
      foreground = colors.selectionForeground;
    in
    {
      BackgroundAlternate = background;
      BackgroundNormal = background;
      DecorationFocus = foreground;
      DecorationHover = foreground;
      ForegroundActive = foreground;
      ForegroundInactive = inactive;
      ForegroundLink = foreground;
      ForegroundNegative = foreground;
      ForegroundNeutral = foreground;
      ForegroundNormal = foreground;
      ForegroundPositive = foreground;
      ForegroundVisited = foreground;
    };
in
{
  "ColorEffects:Disabled" = {
    ColorAmount = 0;
    ColorEffect = 0;
    ContrastAmount = "0.65";
    ContrastEffect = 1;
    IntensityAmount = "0.1";
    IntensityEffect = 2;
  };
  "ColorEffects:Inactive" = {
    ChangeSelectionColor = false;
    ColorAmount = "0.025";
    ColorEffect = 2;
    ContrastAmount = "0.1";
    ContrastEffect = 2;
    Enable = false;
    IntensityAmount = 0;
    IntensityEffect = 0;
  };
  "Colors:Button" = surface colors.controlBackground colors.hoveredControlBackground;
  "Colors:Complementary" = popover;
  "Colors:Header" = surface colors.toolbarBackground colors.controlBackground;
  "Colors:Header][Inactive" =
    standard colors.secondaryBackground colors.sidebarBackground colors.inactiveToolbarLabel
      colors.inactiveToolbarSecondaryLabel;
  "Colors:Selection" = selected colors.activeSelectionBackground colors.label;
  "Colors:Selection][Inactive" =
    selected colors.inactiveSelectionBackground colors.inactiveSelectionLabel;
  "Colors:Tooltip" = popover;
  "Colors:View" =
    standard colors.contentBackground colors.secondaryBackground colors.documentText
      colors.placeholder;
  "Colors:Window" = surface colors.windowBackground colors.secondaryBackground;
  General = {
    ColorScheme = colorScheme;
    Name = colorScheme;
    # Keep the explicit inactive colors when Plasma applies the scheme.
    TintFactor = 0;
    shadeSortColumn = true;
  };
  KDE.contrast = 4;
  WM = {
    activeBackground = colors.toolbarBackground;
    activeBlend = colors.toolbarBackground;
    activeForeground = colors.label;
    inactiveBackground = colors.secondaryBackground;
    inactiveBlend = colors.secondaryBackground;
    inactiveForeground = colors.inactiveToolbarLabel;
  };
}

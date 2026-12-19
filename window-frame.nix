{ appearance }:

let
  inherit (appearance) colorAlpha kconfigRgb;
  inherit (appearance.metrics.windowFrame) radius outlineWidth outerOutlineWidth;
  inherit (appearance.scheme.frame) outerOutline;
  outline = appearance.scheme.palette.state.strongBorder;
in
{
  kwinrc = {
    "org.kde.kdecoration2" = {
      ButtonsOnLeft = "";
      ButtonsOnRight = "IAX";
    };
    Plugins.kwin4_effect_shapecornersEnabled = true;
    Round-Corners = {
      Size = radius;
      InactiveCornerRadius = radius;
      UseSquircleShape = false;
      UseNativeDecorationShadows = true;
      DisableRoundMaximize = true;
      DisableOutlineMaximize = true;
      DisableRoundFullScreen = true;
      DisableOutlineFullScreen = true;
      DisableRoundTile = true;
      DisableOutlineTile = true;

      OutlineThickness = outlineWidth;
      InactiveOutlineThickness = outlineWidth;
      OutlineColor = kconfigRgb outline;
      InactiveOutlineColor = kconfigRgb outline;
      ActiveOutlineAlpha = colorAlpha outline;
      InactiveOutlineAlpha = colorAlpha outline;
      ActiveOutlineUseCustom = true;
      InactiveOutlineUseCustom = true;
      ActiveOutlineUsePalette = false;
      InactiveOutlineUsePalette = false;
      OutlineIsGradient = false;
      InactiveOutlineIsGradient = false;

      SecondOutlineThickness = 0;
      InactiveSecondOutlineThickness = 0;

      OuterOutlineThickness = outerOutlineWidth;
      InactiveOuterOutlineThickness = outerOutlineWidth;
      OuterOutlineColor = kconfigRgb outerOutline;
      InactiveOuterOutlineColor = kconfigRgb outerOutline;
      ActiveOuterOutlineAlpha = colorAlpha outerOutline;
      InactiveOuterOutlineAlpha = colorAlpha outerOutline;
      ActiveOuterOutlineUseCustom = true;
      InactiveOuterOutlineUseCustom = true;
      ActiveOuterOutlineUsePalette = false;
      InactiveOuterOutlineUsePalette = false;
      OuterOutlineIsGradient = false;
      InactiveOuterOutlineIsGradient = false;
    };
  };

  breezerc = {
    Common.OutlineEnabled = false;
    Windeco = {
      TitleAlignment = "AlignCenterFullWidth";
      DrawBackgroundGradient = false;
    };
  };
}

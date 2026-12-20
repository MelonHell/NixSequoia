{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  inherit (sequoiaAppearance.metrics) dolphinPlaces type;
  inherit (sequoiaAppearance.scheme.palette)
    control
    selection
    state
    surface
    ;
in
lib.mkIf config.sequoia.apps.dolphin.enable {
  environment.plasma6.excludePackages = [ pkgs.kdePackages.dolphin ];
  environment.systemPackages = [ (pkgs.callPackage ../packages/sequoia-dolphin { }) ];

  environment.etc."xdg/dolphinrc".text =
    lib.generators.toINI { } {
      General = {
        # Full-width macOS Finder-like status bar with zoom slider (avoids the floating bottom-left stub).
        ShowStatusBar = "FullWidth";
        ShowZoomSlider = true;
        # Hide KDE's hover "+" selection badge on file icons.
        ShowSelectionToggle = false;
        # Tabs span the full window width evenly like Finder.
        TabStyle = "FullWidth";
        RenameInline = true;
        GlobalViewProps = true;
      };
      IconsMode = {
        IconSize = 80;
        PreviewSize = 80;
        TextWidthIndex = 0;
        MaximumTextLines = 2;
      };
      DetailsMode = {
        IconSize = 16;
        PreviewSize = 22;
        LeftPadding = 12;
        RightPadding = 12;
        HighlightEntireRow = true;
        ExpandableFolders = true;
      };
      PlacesPanel."IconSize[$i]" = dolphinPlaces.iconSize;
      SequoiaPlaces = lib.mapAttrs' (name: lib.nameValuePair "${name}[$i]") {
        LeadingInset = dolphinPlaces.leadingInset;
        IconTextGap = dolphinPlaces.iconTextGap;
        RowGap = dolphinPlaces.rowGap;
        BodyPixelSize = type.body;
        SectionPixelSize = type.caption;
        AccentColor = control.accent;
        ContentShadow = state.dolphinPlacesContentShadow;
        ContentShadowRadius = dolphinPlaces.contentShadowRadius;
        SidebarTint = surface.dolphinPlacesTint;
        SelectedBackground = selection.dolphinPlacesBackground;
        SelectionInset = dolphinPlaces.selectionInset;
        SelectionRadius = 6;
      };
    }
    + ''

      [MainWindow][Toolbar mainToolBar]
      IconSize=16
      ToolButtonStyle=IconOnly
    '';
}

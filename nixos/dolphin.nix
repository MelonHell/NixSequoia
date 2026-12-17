{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  inherit (sequoiaAppearance.metrics) controlRadius dolphinPlaces type;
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

  environment.etc."xdg/dolphinrc".text = lib.generators.toINI { } {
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
      SelectionRadius = controlRadius;
    };
  };
}

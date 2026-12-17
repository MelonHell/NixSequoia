{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  inherit (sequoiaAppearance) scheme;
  inherit (sequoiaAppearance.metrics) windowFrame;
  inherit (scheme.palette)
    control
    selection
    state
    surface
    text
    ;
  buttonAssets = pkgs.callPackage ../../packages/window-buttons { appearance = sequoiaAppearance; };
  buttonClasses = {
    close = "titlebar-close";
    maximize = "titlebar-max";
    minimize = "titlebar-min";
    restore = "titlebar-restore";
  };
  buttonMappings = lib.concatStringsSep "\n\n" (
    lib.mapAttrsToList (
      button: states:
      let
        declarations = lib.concatMapStringsSep "\n" (
          state: ''--sequoia-button-${state}: url("sequoia-buttons/${button}-${state}.svg");''
        ) states;
      in
      "        & .${buttonClasses.${button}} {\n${declarations}\n        }"
    ) buttonAssets.states
  );
  colors =
    lib.mapAttrs (_: sequoiaAppearance.cssColor) {
      contentBackground = surface.content;
      secondaryBackground = surface.secondary;
      sidebarBackground = surface.sidebar;
      toolbarBackground = surface.toolbar;
      windowBackground = surface.window;
      popoverBackground = surface.popover;
      menuBackground = surface.menu;
      controlBackground = surface.control;
      focusedFieldBackground = sequoiaAppearance.composite state.hover surface.control;
      label = text.label;
      secondaryLabel = text.secondaryLabel;
      disabledLabel = text.tertiaryLabel;
      documentText = text.document;
      link = text.link;
      visitedLink = text.visitedLink;
      controlAccent = control.accent;
      accentFill = control.accentFill;
      accentFillHover = sequoiaAppearance.composite state.hover control.accentFill;
      accentFillPressed = sequoiaAppearance.composite state.pressed control.accentFill;
      activeSelectionBackground = selection.activeBackground;
      pressedSelectionBackground = sequoiaAppearance.composite state.pressed selection.activeBackground;
      textSelectionBackground = selection.textBackground;
      selectedText = selection.foreground;
      inherit (state)
        border
        hover
        popupShadow
        pressed
        separator
        strongBorder
        ;
    }
    // {
      colorScheme = if scheme.dark then "dark" else "light";
    };
  chromeVariables = colors // {
    inherit buttonMappings;
    titlebarPadding = toString windowFrame.titlebarPadding;
    titlebarButtonDiameter = toString windowFrame.titlebarButtonDiameter;
    titlebarButtonSize = toString windowFrame.titlebarButtonSize;
    titlebarButtonSpacing = toString windowFrame.titlebarButtonSpacing;
  };
  chromeSource = lib.replaceStrings [ "@layout@" "@urlbar@" "@panels@" "@icons@" ] (map
    builtins.readFile
    [
      ./layout.css
      ./urlbar.css
      ./chromefox-panels.css
      ./chromefox-icons.css
    ]
  ) (builtins.readFile ./sequoia.css);
  renderStylesheet =
    name: source: variables:
    let
      parts = builtins.split "@([A-Za-z][A-Za-z0-9]*)@" source;
      placeholders = map builtins.head (builtins.filter builtins.isList parts);
    in
    pkgs.replaceVars (pkgs.writeText name source) (lib.getAttrs placeholders variables);
  chrome = renderStylesheet "sequoia-firefox-chrome.css" chromeSource chromeVariables;
  internal =
    renderStylesheet "sequoia-firefox-internal.css" (builtins.readFile ./internal.css)
      colors;
  resources = pkgs.writeText "sequoia-firefox-resources.json" (
    builtins.toJSON {
      archives."browser/omni.ja" = {
        "chrome/browser/skin/classic/browser/browser.css" = chrome;
        "chrome/browser/builtin-addons/newtab/data/css/activity-stream.css" = internal;
        "chrome/browser/builtin-addons/newtab/data/css/nova/activity-stream.css" = internal;
        "chrome/browser/skin/classic/browser/privatebrowsing/aboutPrivateBrowsing.css" = internal;
        "chrome/browser/content/browser/firefoxview/firefoxview.css" = internal;
        "chrome/browser/content/browser/firefoxview/card-container.css" = internal;
      };
      archives."omni.ja"."chrome/toolkit/skin/classic/global/aboutReader.css" = internal;
      icons = {
        "sequoia-buttons" = lib.concatLists (
          lib.mapAttrsToList (button: map (state: "${button}-${state}.svg")) buttonAssets.states
        );
        "chromefox-icons" = [
          "back.svg"
          "downloads.svg"
          "extension.svg"
          "forward.svg"
          "menu.svg"
          "new-tab.svg"
          "refresh-1x.svg"
          "stop-1x.svg"
        ];
      };
    }
  );
in
{
  config.programs.firefox.package =
    lib.mkIf (config.programs.firefox.enable && config.sequoia.apps.firefox.enable)
      (
        lib.mkDefault (
          pkgs.firefox.overrideAttrs (previous: {
            buildCommand = previous.buildCommand + ''
              ${pkgs.python3}/bin/python ${./patch-omni.py} "$out/lib/firefox" ${resources} ${buttonAssets}/icons ${./chromefox/icons}
              install -Dm644 ${./chromefox/LICENSE} "$out/share/doc/sequoia-firefox/ChromeFox-LICENSE"
            '';
          })
        )
      );
}

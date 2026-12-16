{
  lib,
  runCommand,
  python3,
  appearance ? import ../../appearance.nix { inherit lib; },
  ayugram-desktop,
  writeText,
}:

let
  inherit (appearance.scheme.palette)
    control
    selection
    state
    surface
    system
    text
    ;
  inherit (appearance) composite;
  hoverOn = composite state.hover;
  pressOn = composite state.pressed;
  # A media selection overlays the image or sticker so its contents remain visible.
  mediaSelection = "#66${lib.removePrefix "#" selection.activeBackground}";
  colors = {
    windowBg = surface.content;
    windowFg = text.label;
    windowBgOver = hoverOn surface.content;
    windowBgRipple = pressOn surface.content;
    windowFgOver = text.label;
    windowSubTextFg = text.secondaryLabel;
    windowSubTextFgOver = text.secondaryLabel;
    windowBoldFg = text.label;
    windowBoldFgOver = text.label;
    windowBgActive = control.accentFill;
    windowFgActive = selection.foreground;
    windowActiveTextFg = text.link;
    windowShadowFgFallback = surface.content;
    shadowFg = state.popupShadow;

    activeButtonBg = control.accentFill;
    activeButtonBgOver = hoverOn control.accentFill;
    activeButtonBgRipple = pressOn control.accentFill;
    activeButtonFg = selection.foreground;
    activeButtonFgOver = selection.foreground;
    activeButtonSecondaryFg = selection.foreground;
    activeLineFg = control.accent;
    activeLineFgError = system.red;
    lightButtonBg = surface.secondary;
    lightButtonBgOver = hoverOn surface.secondary;
    lightButtonBgRipple = pressOn surface.secondary;
    lightButtonFg = text.link;
    attentionButtonFg = system.red;
    attentionButtonFgOver = system.red;
    outlineButtonBgOver = state.hover;
    outlineButtonBgRipple = state.pressed;
    outlineButtonOutlineFg = control.accent;
    menuBg = surface.menu;
    menuBgOver = hoverOn surface.menu;
    menuBgRipple = pressOn surface.menu;
    menuIconFg = text.secondaryLabel;
    menuIconFgOver = text.label;
    menuSubmenuArrowFg = text.secondaryLabel;
    menuFgDisabled = text.tertiaryLabel;
    menuSeparatorFg = state.separator;
    placeholderFg = text.placeholder;
    placeholderFgActive = text.placeholder;
    inputBorderFg = state.border;
    filterInputBorderFg = control.accent;
    filterInputInactiveBg = surface.window;
    filterInputActiveBg = surface.window;
    checkboxFg = text.secondaryLabel;
    sliderBgInactive = surface.control;
    sliderBgActive = control.accent;
    tooltipBg = surface.popover;
    tooltipFg = text.label;
    tooltipBorderFg = state.strongBorder;
    titleBg = surface.secondary;
    titleBgActive = surface.toolbar;
    titleButtonBgActive = surface.toolbar;
    titleButtonCloseBgActive = surface.toolbar;
    titleButtonBgOver = hoverOn surface.secondary;
    titleButtonBgActiveOver = hoverOn surface.toolbar;
    titleButtonFg = text.secondaryLabel;
    titleFg = text.secondaryLabel;
    titleFgActive = text.label;
    trayCounterBg = system.red;
    trayCounterFg = selection.foreground;
    cancelIconFg = text.secondaryLabel;
    cancelIconFgOver = text.label;
    boxBg = surface.window;
    boxTextFgGood = system.green;
    boxTextFgError = system.red;
    boxTitleFg = text.label;
    boxSearchBg = surface.window;
    boxTitleAdditionalFg = text.secondaryLabel;
    contactsBg = surface.content;
    contactsBgOver = hoverOn surface.content;
    contactsStatusFg = text.secondaryLabel;
    contactsStatusFgOver = text.secondaryLabel;
    contactsStatusFgOnline = text.link;
    introTitleFg = text.label;
    introDescriptionFg = text.secondaryLabel;
    introErrorFg = system.red;

    dialogsBg = surface.sidebar;
    dialogsNameFg = text.label;
    dialogsDateFg = text.secondaryLabel;
    dialogsTextFg = text.secondaryLabel;
    dialogsTextFgService = text.link;
    dialogsDraftFg = system.red;
    dialogsVerifiedIconBg = text.link;
    dialogsVerifiedIconFg = surface.sidebar;
    dialogsSendingIconFg = text.secondaryLabel;
    dialogsSentIconFg = text.link;
    dialogsUnreadBg = control.accentFill;
    dialogsUnreadBgMuted = surface.control;
    dialogsUnreadFg = selection.foreground;
    dialogsBgOver = hoverOn surface.sidebar;
    dialogsOnlineBadgeFg = system.green;
    dialogsDateFgOver = text.secondaryLabel;
    dialogsTextFgOver = text.secondaryLabel;
    dialogsTextFgServiceOver = text.link;
    dialogsVerifiedIconBgOver = text.link;
    dialogsVerifiedIconFgOver = hoverOn surface.sidebar;
    dialogsSentIconFgOver = text.link;
    dialogsUnreadBgOver = control.accentFill;
    dialogsUnreadBgMutedOver = surface.control;
    dialogsBgActive = selection.activeBackground;
    dialogsDateFgActive = selection.foreground;
    dialogsTextFgActive = selection.foreground;
    dialogsDraftFgActive = selection.foreground;
    dialogsUnreadBgMutedActive = composite text.label selection.activeBackground;
    dialogsUnreadFgActive = selection.activeBackground;
    dialogsRippleBg = pressOn surface.sidebar;
    dialogsRippleBgActive = pressOn selection.activeBackground;
    searchedBarBg = surface.window;
    searchedBarFg = text.secondaryLabel;
    topBarBg = surface.toolbar;
    emojiPanCategories = surface.popover;
    emojiPanHeaderFg = text.secondaryLabel;
    emojiPanHeaderBg = surface.popover;
    emojiIconFg = text.secondaryLabel;
    emojiIconFgActive = text.link;
    sideBarBg = surface.secondary;
    sideBarBgActive = selection.activeBackground;
    sideBarBgRipple = pressOn surface.secondary;
    sideBarTextFg = text.secondaryLabel;
    sideBarTextFgActive = selection.foreground;
    sideBarIconFg = text.secondaryLabel;
    sideBarIconFgActive = selection.foreground;
    sideBarBadgeBg = control.accentFill;
    sideBarBadgeBgMuted = surface.control;

    profileStatusFgOver = text.secondaryLabel;
    profileAdminStartFg = text.link;
    historyTextInFg = text.document;
    historyTextOutFg = text.document;
    historyLinkInFg = text.link;
    historyLinkInFgSelected = selection.foreground;
    historyLinkOutFg = selection.foreground;
    historyLinkOutFgSelected = selection.foreground;
    historyOutIconFg = text.document;
    historySendingOutIconFg = text.document;
    historySendingInIconFg = text.secondaryLabel;
    historyCallArrowInFg = text.link;
    historyUnreadBarBg = surface.secondary;
    historyUnreadBarFg = text.label;
    msgInBg = surface.window;
    msgOutBg = control.accentFill;
    # Telegram uses the same background for selected messages and selected text.
    msgInBgSelected = selection.textBackground;
    msgOutBgSelected = selection.textBackground;
    msgSelectOverlay = mediaSelection;
    msgStickerOverlay = mediaSelection;
    msgInServiceFg = text.link;
    msgOutServiceFg = selection.foreground;
    msgInDateFg = text.secondaryLabel;
    msgOutDateFg = selection.foreground;
    msgServiceBg = surface.secondary;
    msgServiceBgSelected = selection.textBackground;
    msgInReplyBarColor = text.link;
    msgOutReplyBarColor = selection.foreground;
    msgInMonoFg = text.link;
    msgOutMonoFg = text.document;
    msgInMonoFgSelected = selection.foreground;
    msgOutMonoFgSelected = selection.foreground;
    msgFileThumbLinkOutFg = selection.foreground;
    msgFileInBg = control.accentFill;
    msgFileInBgOver = hoverOn control.accentFill;
    msgFileInBgSelected = pressOn control.accentFill;
    msgFileOutBg = hoverOn control.accentFill;
    msgFileOutBgOver = pressOn control.accentFill;
    msgFileOutBgSelected = control.accentFill;
    historyToDownBg = surface.control;
    historyToDownBgOver = hoverOn surface.control;
    historyToDownBgRipple = pressOn surface.control;
    historyToDownFg = text.secondaryLabel;
    historyComposeAreaBg = surface.content;
    historySendIconFg = control.accent;
    historySendIconFgOver = text.link;
    historyPinnedBg = surface.secondary;
    historyReplyIconFg = text.link;
    historyComposeButtonBgOver = hoverOn surface.content;
    historyComposeButtonBgRipple = pressOn surface.content;
  };
  palette = writeText "sequoia-telegram-colors.json" (
    builtins.toJSON (lib.mapAttrs (_: appearance.cssColor) colors)
  );
in
runCommand "sequoia-telegram-theme"
  {
    nativeBuildInputs = [ python3 ];
  }
  ''
    mkdir -p "$out/share/themes"
    python3 ${./build-theme.py} \
      ${ayugram-desktop.unwrapped.src}/Telegram/Resources/night.tdesktop-theme \
      ${palette} '${surface.content}' "$out/share/themes/Sequoia.tdesktop-theme"
  ''

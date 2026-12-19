export default {
  "defaultScheme": "dark",
  "fonts": {
    "text": "SF Pro Text",
    "display": "SF Pro Display",
    "rounded": "SF Pro Rounded",
    "mono": "SF Mono",
    "regularPointSize": 10,
    "smallPointSize": 8,
    "titlePixelSize": 13
  },
  "metrics": {
    "type": {
      "body": 13,
      "supporting": 12,
      "caption": 11
    },
    "controlRadius": 5,
    "menuRadius": 8,
    "menuBarHeight": 24,
    "menuBarBaselineInset": 8,
    "menuBarPopupGap": 1,
    "menuBarLabelGap": 20,
    "popupRadius": 14,
    "notificationCardWidth": 346,
    "notificationCardRadius": 16,
    "notificationSideInset": 6,
    "session": {
      "avatarSize": 56,
      "avatarCenter": 0.862,
      "authCenter": 0.91,
      "authWidth": 160,
      "authHeight": 28,
      "authLeadingPadding": 15,
      "authTrailingPadding": 1,
      "authBulletSize": 10,
      "accountNameCenter": 0.909,
      "accountNameSize": 15,
      "passwordHintCenter": 0.936,
      "statusTopInset": 2,
      "statusTrailingInset": 22,
      "statusSpacing": 16
    },
    "statusIndicators": {
      "batteryOutlineOpacity": 0.76,
      "networkInactiveOpacity": 0.33
    },
    "dolphinPlaces": {
      "leadingInset": 20,
      "iconSize": 16,
      "iconTextGap": 8,
      "rowGap": 12,
      "selectionInset": 10,
      "contentShadowRadius": 1
    },
    "cursorSize": 24,
    "blur": {
      "strength": 15,
      "saturation": 170,
      "noise": 0
    },
    "windowFrame": {
      "radius": 10,
      "outlineWidth": 1,
      "outerOutlineWidth": 1,
      "titlebarPadding": 4,
      "titlebarButtonSpacing": 0,
      "titlebarButtonSize": 20,
      "titlebarButtonDiameter": 12
    }
  },
  "ui": {
    "type": {
      "badge": 10,
      "title": 14,
      "heading": 16,
      "barSymbol": 20,
      "search": 24,
      "weight": {
        "medium": 500,
        "semibold": 600,
        "bold": 700
      }
    },
    "radius": {
      "tiny": 2,
      "row": 7,
      "field": 8
    },
    "space": {
      "xxs": 2,
      "xs": 4,
      "s": 6,
      "m": 8,
      "l": 12,
      "xl": 16
    },
    "size": {
      "menuRow": 22,
      "scrollBar": 7,
      "tail": 8,
      "tile": 50
    },
    "motion": {
      "instant": 105,
      "quick": 120,
      "standard": 150,
      "slow": 220,
      "loop": 1160
    },
    "delay": {
      "tooltip": 500,
      "dockTooltip": 0,
      "dockTooltipPreview": 0,
      "dockPreview": 80,
      "dockReveal": 140,
      "dockRevealFullscreen": 500,
      "edgeHide": 320,
      "recentDwell": 1500,
      "spotlightHint": 700,
      "taskPreview": 360,
      "debounce": 120,
      "settle": 80,
      "wheelIdle": 300,
      "confirm": 4000,
      "launchBounce": 12000,
      "mediaTick": 1000,
      "osdHide": 1500,
      "osdWarmup": 1200,
      "publish": 60
    },
    "focus": {
      "ringWidth": 2
    }
  },
  "schemes": {
    "dark": {
      "dark": true,
      "assets": {
        "iconTheme": "Sequoia-Icons-Dark",
        "cursorTheme": "macOS",
        "colorScheme": "MacSequoiaDark",
        "gtkTheme": "Sequoia-Dark",
        "kvantumTheme": "Sequoia-Dark",
        "plasmaStyleDirectory": "plasma-style",
        "wallpaper": {
          "metadata": "wallpaper.json",
          "url": "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png",
          "hash": "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM="
        }
      },
      "palette": {
        "system": {
          "blue": "#0A84FF",
          "red": "#FF453A",
          "green": "#32D74B",
          "orange": "#FF9F0A",
          "yellow": "#FFD60A",
          "purple": "#BF5AF2",
          "pink": "#FF375F",
          "indigo": "#5E5CE6",
          "mint": "#63E6E2",
          "teal": "#6AC4DC",
          "cyan": "#5AC8F5",
          "brown": "#AC8E68",
          "gray": "#98989D"
        },
        "surface": {
          "content": "#1E1E1E",
          "secondary": "#232323",
          "sidebar": "#282828",
          "dolphinPlacesTint": "#A6282828",
          "toolbar": "#2C2C2C",
          "window": "#323232",
          "popover": "#363636",
          "menu": "#383838",
          "control": "#414141",
          "pressedControl": "#505050"
        },
        "text": {
          "label": "#D9FFFFFF",
          "secondaryLabel": "#8CFFFFFF",
          "tertiaryLabel": "#40FFFFFF",
          "quaternaryLabel": "#1AFFFFFF",
          "placeholder": "#3FFFFFFF",
          "document": "#FFFFFF",
          "link": "#419CFF",
          "visitedLink": "#D6A0FF"
        },
        "control": {
          "accent": "#007AFF",
          "accentFill": "#0066D6",
          "track": "#44FFFFFF"
        },
        "selection": {
          "activeBackground": "#0058D0",
          "inactiveBackground": "#464646",
          "dolphinPlacesBackground": "#33FFFFFF",
          "textBackground": "#3F638B",
          "foreground": "#FFFFFF"
        },
        "state": {
          "separator": "#1AFFFFFF",
          "border": "#14FFFFFF",
          "strongBorder": "#33FFFFFF",
          "hover": "#0FFFFFFF",
          "pressed": "#1AFFFFFF",
          "dolphinPlacesContentShadow": "#4D000000",
          "popupShadow": "#66000000"
        }
      },
      "materials": {
        "dock": {
          "insideStroke": "#262626",
          "separatorStroke": "#0D0D0D",
          "additiveStroke": true,
          "runningIndicator": "#8CFFFFFF",
          "badgeShadow": "#40000000"
        },
        "glassSurface": "#2E2E2E",
        "menuBarTint": "#5C0C0C0C",
        "glassTintOpacity": 0.44,
        "menuGlassOpacity": 0.63,
        "unblurredPopupOpacity": 0.95,
        "bentoCardFill": "#572E2E2E",
        "floatingControlFill": "#20FFFFFF",
        "floatingInputTint": "#28000000"
      },
      "highContrast": {
        "menuBarTint": "#171717",
        "glassTintOpacity": 1,
        "secondaryLabel": "#C9C9C9",
        "tertiaryLabel": "#B4B4B4"
      },
      "session": {
        "backdrop": "#181c22",
        "foreground": "#ffffff",
        "clockOpacity": 0.66,
        "passwordSurface": "#55ffffff",
        "passwordFocus": "#a0ffffff",
        "passwordPlaceholder": "#99ffffff",
        "passwordArrow": "#73ffffff",
        "passwordArrowHighlight": "#bfffffff",
        "loginHint": "#a8ffffff",
        "lockHint": "#aaffffff",
        "progressSurface": "#40ffffff",
        "progressTrack": "#55ffffff",
        "progressFill": "#d9ffffff"
      },
      "frame": {
        "outerOutline": "#000000"
      }
    },
    "light": {
      "dark": false,
      "assets": {
        "iconTheme": "Sequoia-Icons-Light",
        "cursorTheme": "macOS",
        "colorScheme": "MacSequoiaLight",
        "gtkTheme": "Sequoia-Light",
        "kvantumTheme": "Sequoia-Light",
        "plasmaStyleDirectory": "plasma-style",
        "wallpaper": {
          "metadata": "wallpaper.json",
          "url": "https://media.512pixels.net/downloads/macos-wallpapers-6k/15-Sequoia-Sunrise.png",
          "hash": "sha256-E5+AgiNXZzatCQkb4DYVBprtbRtx8AD4okH43nVUZfM="
        }
      },
      "palette": {
        "system": {
          "blue": "#007AFF",
          "red": "#FF3B30",
          "green": "#28CD41",
          "orange": "#FF9500",
          "yellow": "#FFCC00",
          "purple": "#AF52DE",
          "pink": "#FF2D55",
          "indigo": "#5856D6",
          "mint": "#00C7BE",
          "teal": "#59ADC4",
          "cyan": "#55BEF0",
          "brown": "#A2845E",
          "gray": "#8E8E93"
        },
        "surface": {
          "content": "#FFFFFF",
          "secondary": "#F5F5F7",
          "sidebar": "#ECECEF",
          "dolphinPlacesTint": "#B8ECECEF",
          "toolbar": "#F2F2F4",
          "window": "#ECECEC",
          "popover": "#F6F6F6",
          "menu": "#F4F4F4",
          "control": "#FFFFFF",
          "pressedControl": "#E2E2E6"
        },
        "text": {
          "label": "#D9000000",
          "secondaryLabel": "#7F000000",
          "tertiaryLabel": "#45000000",
          "quaternaryLabel": "#1A000000",
          "placeholder": "#3F000000",
          "document": "#000000",
          "link": "#0068DA",
          "visitedLink": "#7B3FB2"
        },
        "control": {
          "accent": "#007AFF",
          "accentFill": "#0066D6",
          "track": "#2E000000"
        },
        "selection": {
          "activeBackground": "#0063E1",
          "inactiveBackground": "#DCDCE0",
          "dolphinPlacesBackground": "#1A000000",
          "textBackground": "#B3D7FF",
          "foreground": "#FFFFFF"
        },
        "state": {
          "separator": "#1A000000",
          "border": "#14000000",
          "strongBorder": "#33000000",
          "hover": "#0D000000",
          "pressed": "#1A000000",
          "dolphinPlacesContentShadow": "#26FFFFFF",
          "popupShadow": "#33000000"
        }
      },
      "materials": {
        "dock": {
          "insideStroke": "#E6FFFFFF",
          "separatorStroke": "#26000000",
          "additiveStroke": false,
          "runningIndicator": "#8C000000",
          "badgeShadow": "#33000000"
        },
        "glassSurface": "#F2F2F2",
        "menuBarTint": "#66FFFFFF",
        "glassTintOpacity": 0.62,
        "menuGlassOpacity": 0.76,
        "unblurredPopupOpacity": 0.96,
        "bentoCardFill": "#80FFFFFF",
        "floatingControlFill": "#14000000",
        "floatingInputTint": "#12000000"
      },
      "highContrast": {
        "menuBarTint": "#F5F5F5",
        "glassTintOpacity": 1,
        "secondaryLabel": "#3A3A3C",
        "tertiaryLabel": "#545458"
      },
      "session": {
        "backdrop": "#181c22",
        "foreground": "#ffffff",
        "clockOpacity": 0.66,
        "passwordSurface": "#55ffffff",
        "passwordFocus": "#a0ffffff",
        "passwordPlaceholder": "#99ffffff",
        "passwordArrow": "#73ffffff",
        "passwordArrowHighlight": "#bfffffff",
        "loginHint": "#a8ffffff",
        "lockHint": "#aaffffff",
        "progressSurface": "#40ffffff",
        "progressTrack": "#55ffffff",
        "progressFill": "#d9ffffff"
      },
      "frame": {
        "outerOutline": "#33000000"
      }
    }
  }
}

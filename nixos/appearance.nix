{ apple-fonts, sequoiaTheme }:
{
  config,
  lib,
  pkgs,
  sequoiaAppearance,
  ...
}:

let
  kvantumThemes = pkgs.buildEnv {
    name = "sequoia-kvantum-themes";
    paths = [
      pkgs.qt6Packages.qtstyleplugin-kvantum
      sequoiaTheme
    ];
    pathsToLink = [ "/share/Kvantum" ];
  };
  loginScreen = pkgs.callPackage ../packages/sequoia-sddm {
    inherit (sequoiaTheme) sessionArtwork;
  };
  # The upstream flake needs a local macOS font to build. The release ships the Linux TTF.
  appleColorEmoji =
    pkgs.runCommand "apple-color-emoji"
      {
        src = pkgs.fetchurl {
          url = "https://github.com/samuelngs/apple-emoji-ttf/releases/download/macos-26-20260722-484daf4e/AppleColorEmoji-Linux.ttf";
          hash = "sha256-43x69iZaxKCvbVe8ZehhCad22ZZug0MzRVf2PaSCUW8=";
        };
      }
      ''
        install -Dm644 "$src" "$out/share/fonts/truetype/AppleColorEmoji.ttf"
      '';
  sfProFonts = apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro;
  whitesurIcons = pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; };
  mactahoeIcons = pkgs.callPackage ../packages/mactahoe-icon-theme { };
  iconsCfg = config.sequoia.icons;
  isDark = sequoiaAppearance.scheme.dark;
  useTahoe = iconsCfg.style == "tahoe";
  whitesurVariant = if isDark then "WhiteSur-dark" else "WhiteSur";
  mactahoeVariant = if isDark then "MacTahoe-dark" else "MacTahoe";
  breezeVariant = if isDark then "breeze-dark" else "breeze";
  iconInherits = lib.optional useTahoe mactahoeVariant ++ [
    whitesurVariant
    breezeVariant
    "hicolor"
  ];
  baseThemeDirs = lib.optional useTahoe "${mactahoeIcons}/share/icons/${mactahoeVariant}" ++ [
    "${whitesurIcons}/share/icons/${whitesurVariant}"
  ];
  sequoiaIcons = pkgs.callPackage ../packages/sequoia-icons {
    themeName = sequoiaTheme.iconTheme;
    inherit (iconsCfg)
      style
      overrides
      autoWrapMissing
      autoWrapExclude
      ;
    dark = isDark;
    inherits = iconInherits;
    inherit baseThemeDirs;
    scanDirs = lib.optionals iconsCfg.autoWrapMissing (
      [ "${config.system.path}/share" ] ++ iconsCfg.extraScanPaths
    );
    fontPath = "${sfProFonts}/share/fonts";
  };
in
{
  fonts = {
    packages = with apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}; [
      sf-pro
      sf-mono
      appleColorEmoji
    ];
    fontconfig.defaultFonts = {
      sansSerif = lib.mkBefore [ sequoiaTheme.fonts.general.family ];
      monospace = lib.mkBefore [ sequoiaTheme.fonts.fixedWidth.family ];
      emoji = lib.mkBefore [
        "Apple Color Emoji"
        "Noto Color Emoji"
      ];
    };
  };

  environment.systemPackages = [
    sequoiaTheme
    sequoiaTheme.decoration
    sequoiaTheme.gtkTheme
    pkgs.kdePackages.plasma-nm
    pkgs.apple-cursor
    # Qt5 looks in the plugin’s share directory, which this package links to qt6Kvantum.
    (pkgs.libsForQt5.qtstyleplugin-kvantum.override { qt6Kvantum = kvantumThemes; })
    pkgs.qt6Packages.qtstyleplugin-kvantum
    (pkgs.callPackage ../packages/kde-rounded-corners { })
    whitesurIcons
  ]
  ++ lib.optional useTahoe mactahoeIcons
  ++ lib.optional config.sequoia.sddm.enable loginScreen;

  services.displayManager.sddm = lib.mkIf config.sequoia.sddm.enable {
    theme = loginScreen.themeName;
    extraPackages = [ pkgs.kdePackages.plasma-nm ];
    settings.Theme = {
      CursorTheme = sequoiaTheme.cursorTheme;
      CursorSize = sequoiaAppearance.metrics.cursorSize;
    };
  };

  environment.sessionVariables.XDG_DATA_DIRS = [ "/etc/sequoia/icons/share" ];

  environment.etc =
    lib.mapAttrs' (
      file: settings:
      lib.nameValuePair "xdg/${file}" {
        text = lib.generators.toINI {
          # KConfig writes nested groups as adjacent bracket pairs.
          mkSectionName = lib.replaceStrings [ "/" ] [ "][" ];
        } settings;
      }
    ) (builtins.removeAttrs sequoiaTheme.kdeSettings.system [ "kdeglobals" ])
    // {
      "xdg/kdeglobals".source = sequoiaTheme.kdeglobals;
      # The patched Plasma lock screen links its artwork from here.
      "sequoia/session".source = sequoiaTheme.sessionArtwork;
      # Overlay icon theme exposed via XDG_DATA_DIRS (outside systemPackages so autoWrapMissing can scan config.system.path).
      "sequoia/icons/share".source = "${sequoiaIcons}/share";
    };
  programs.dconf.profiles.user.databases = [ { settings = sequoiaTheme.gtkDconfSettings; } ];
}

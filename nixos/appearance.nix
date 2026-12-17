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
    (pkgs.whitesur-icon-theme.override { themeVariants = [ "default" ]; })
  ]
  ++ lib.optional config.sequoia.sddm.enable loginScreen;

  services.displayManager.sddm = lib.mkIf config.sequoia.sddm.enable {
    theme = loginScreen.themeName;
    extraPackages = [ pkgs.kdePackages.plasma-nm ];
    settings.Theme = {
      CursorTheme = sequoiaTheme.cursorTheme;
      CursorSize = sequoiaAppearance.metrics.cursorSize;
    };
  };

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
    };
  programs.dconf.profiles.user.databases = [ { settings = sequoiaTheme.gtkDconfSettings; } ];
}

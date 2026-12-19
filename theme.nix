{ apple-fonts, plasma-manager }:
{
  config,
  lib,
  options,
  pkgs,
  ...
}:

let
  appearance = import ./appearance.nix {
    inherit lib;
    theme = config.sequoia.theme;
  };
  sequoiaTheme = pkgs.callPackage ./packages/sequoia-theme {
    inherit appearance;
    customWallpaper = config.sequoia.wallpaper;
  };
in
{
  imports = [
    ./apps/firefox
    ./nixos/dolphin.nix
    (import ./nixos/appearance.nix { inherit apple-fonts sequoiaTheme; })
    (import ./nixos/greeter.nix { inherit sequoiaTheme; })
    ./nixos/plymouth.nix
  ];

  options.sequoia = {
    theme = lib.mkOption {
      type = lib.types.enum [
        "dark"
        "light"
      ];
      default = "dark";
      description = "Color scheme for NixSequoia shell, Plasma, Kvantum, GTK, and themed apps.";
    };
    wallpaper = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Optional custom wallpaper path overriding the default Sequoia wallpaper.";
    };
    greeter = lib.mkOption {
      type = lib.types.enum [
        "greetd"
        "sddm"
        "none"
      ];
      default = "greetd";
      description = "Login screen backend: 'greetd' (fast Quickshell Sequoia greeter), 'sddm' (legacy SDDM theme), or 'none'.";
    };
    sddm.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Legacy toggle; prefer sequoia.greeter = 'sddm' or 'greetd'.";
    };
    lockscreen.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to patch Plasma's lock screen with the Sequoia lock screen theme.";
    };
    plymouth.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable the minimalist macOS Sequoia-style Plymouth boot splash and quiet boot parameters.";
    };
    plasmashell.enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to keep KDE plasmashell running (for desktop icons/widgets). Disabled by default; Quickshell renders the wallpaper, clipboard history, notifications, dock, and menu bar natively.";
    };
    icons = {
      style = lib.mkOption {
        type = lib.types.enum [
          "sequoia"
          "tahoe"
        ];
        default = "sequoia";
        description = "Icon design base: 'sequoia' (WhiteSur + Sequoia squircle) or 'tahoe' (MacTahoe + Liquid Glass squircle).";
      };
      autoWrapMissing = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Automatically wrap uncovered system desktop app icons into Sequoia/Tahoe squircles.";
      };
      extraScanPaths = lib.mkOption {
        type = lib.types.listOf (lib.types.either lib.types.path lib.types.str);
        default = [ ];
        description = "Additional XDG share directories to scan for uncovered desktop icons when autoWrapMissing is enabled.";
      };
      autoWrapExclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Icon names to skip during automatic squircle wrapping.";
      };
      overrides = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              alias = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Name of an existing icon in the base icon theme to symlink.";
              };
              variant = lib.mkOption {
                type = lib.types.nullOr (lib.types.enum [ "dark" ]);
                default = null;
                description = "Select the dark tile variant from MacOS-Like prebuilt/Dark (when style = 'tahoe'). Can be used alone or with alias.";
              };
              source = lib.mkOption {
                type = lib.types.nullOr (lib.types.either lib.types.path lib.types.str);
                default = null;
                description = "Path to a ready-made SVG, PNG, JPEG, WebP, or ICNS icon file.";
              };
              generate = lib.mkOption {
                type = lib.types.nullOr (
                  lib.types.submodule {
                    options = {
                      foreground = lib.mkOption {
                        type = lib.types.nullOr (lib.types.either lib.types.path lib.types.str);
                        default = null;
                        description = "Source logo/image (SVG, PNG, JPEG, WebP, or ICNS) to place into a macOS squircle.";
                      };
                      text = lib.mkOption {
                        type = lib.types.nullOr lib.types.str;
                        default = null;
                        description = "Monogram text (1–4 chars) when generating an icon without a foreground image.";
                      };
                      mode = lib.mkOption {
                        type = lib.types.enum [
                          "auto"
                          "badge"
                          "crop"
                        ];
                        default = "badge";
                        description = "'badge' places foreground inside a tile, 'crop' masks a full-bleed image into a squircle, 'auto' picks based on transparency.";
                      };
                      scale = lib.mkOption {
                        type = lib.types.number;
                        default = 0.72;
                        description = "Foreground size relative to the 896px squircle tile.";
                      };
                      offsetY = lib.mkOption {
                        type = lib.types.number;
                        default = 0.0;
                        description = "Vertical offset of the foreground as a fraction of the tile height.";
                      };
                      background = lib.mkOption {
                        type = lib.types.either lib.types.str (lib.types.listOf lib.types.str);
                        default = "auto";
                        description = "Tile background: 'auto', 'dark', 'light', '#RRGGBB', or [ '#TOP' '#BOTTOM' ].";
                      };
                      tint = lib.mkOption {
                        type = lib.types.nullOr lib.types.str;
                        default = null;
                        description = "Optional #RRGGBB tint applied to monochrome glyphs.";
                      };
                      style = lib.mkOption {
                        type = lib.types.nullOr (
                          lib.types.enum [
                            "sequoia"
                            "tahoe"
                          ]
                        );
                        default = null;
                        description = "Optional per-icon design override ('sequoia' or 'tahoe'); defaults to sequoia.icons.style.";
                      };
                    };
                  }
                );
                default = null;
                description = "Procedurally generate a Sequoia or Tahoe squircle icon at Nix build time.";
              };
              macosIcons = lib.mkOption {
                type = lib.types.nullOr (
                  lib.types.submodule {
                    options = {
                      id = lib.mkOption {
                        type = lib.types.nullOr lib.types.str;
                        default = null;
                        description = "macosicons.com icon ID (e.g. 'H1OizYjA9A' or 'modrinth-H1OizYjA9A').";
                      };
                      url = lib.mkOption {
                        type = lib.types.nullOr lib.types.str;
                        default = null;
                        description = "macosicons.com icon page URL or direct .icns/.png asset URL.";
                      };
                      hash = lib.mkOption {
                        type = lib.types.str;
                        description = "SRI sha256 hash of the downloaded icon (get it via `nix run github:MelonHell/NixSequoia#fetch-macosicon -- <id-or-url>`).";
                      };
                      normalize = lib.mkOption {
                        type = lib.types.bool;
                        default = true;
                        description = "Fit the fetched macOS icon to the 56/64 WhiteSur/MacTahoe grid with unified shadow and rim; set false to keep the raw .icns/.png untouched.";
                      };
                      style = lib.mkOption {
                        type = lib.types.nullOr (
                          lib.types.enum [
                            "sequoia"
                            "tahoe"
                          ]
                        );
                        default = null;
                        description = "Optional per-icon design override when normalize is true; defaults to sequoia.icons.style.";
                      };
                    };
                  }
                );
                default = null;
                description = "Fetch an icon directly from macosicons.com by ID or URL (fixed-output Nix derivation).";
              };
            };
          }
        );
        default = { };
        description = "Per-application icon overrides keyed by the Icon= name in the application's .desktop file.";
      };
    };
    apps = {
      firefox.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to apply the Sequoia theme to Firefox when programs.firefox.enable is true.";
      };
      dolphin.enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Whether to install the Sequoia-patched Dolphin file manager and Places styling.";
      };
      telegram.enable = lib.mkEnableOption "the Sequoia theme for AyuGram Telegram";
    };
  };

  config = {
    _module.args.sequoiaAppearance = appearance;
    environment.systemPackages = lib.optional config.sequoia.apps.telegram.enable (
      pkgs.callPackage ./apps/telegram/theme.nix { inherit appearance; }
    );
    nixpkgs.overlays = lib.optional config.sequoia.lockscreen.enable (
      final: prev: {
        kdePackages = prev.kdePackages.overrideScope (
          _: kprev: {
            plasma-desktop = final.callPackage ./packages/plasma-desktop {
              inherit (kprev) plasma-desktop;
            };
          }
        );
      }
    );
  }
  // lib.optionalAttrs (options ? home-manager) {
    home-manager.sharedModules = [
      plasma-manager.homeModules.plasma-manager
      (import ./home { inherit sequoiaTheme; })
    ];
  };
}

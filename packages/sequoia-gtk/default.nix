{
  appearance,
  callPackage,
  lib,
  runCommand,
  writeText,
}:

let
  inherit (appearance) metrics scheme;
  inherit (scheme.assets) gtkTheme;
  buttons = callPackage ../window-buttons { inherit appearance; };

  # GTK3 accepts rgba() for translucent colors. Appearance stores them as Qt #AARRGGBB.
  cssColor =
    color:
    if builtins.stringLength color == 9 then
      "rgba(${appearance.kconfigRgb color}, ${toString (appearance.colorAlpha color / 255.0)})"
    else
      color;
  tokens =
    lib.concatMapAttrs (
      group: roles:
      lib.mapAttrs' (name: color: lib.nameValuePair "@seq_${group}_${name}" (cssColor color)) roles
    ) scheme.palette
    // {
      "@controlRadius@" = toString metrics.controlRadius;
      "@menuRadius@" = toString metrics.menuRadius;
      "@windowRadius@" = toString metrics.windowFrame.radius;
      "@titlebarButtonSpacing@" = toString metrics.windowFrame.titlebarButtonSpacing;
      # GtkHeaderBar in GTK3 adds a 6px box spacing outside the CSS button.
      "@gtk3TitlebarButtonMargin@" = toString ((metrics.windowFrame.titlebarButtonSpacing - 6) / 2.0);
    };
  render =
    source:
    lib.concatMapStrings (
      piece: if builtins.isList piece then tokens.${builtins.head piece} else piece
    ) (builtins.split "(@seq_[A-Za-z0-9_]+|@[A-Za-z][A-Za-z0-9]*@)" source);
  windowControls = import ./window-controls.nix {
    inherit (buttons) states;
    inherit (metrics.windowFrame) titlebarButtonDiameter titlebarButtonSize;
  };
  overrides =
    extra:
    render (builtins.readFile ./common.css + "\n" + builtins.readFile extra) + "\n" + windowControls;
  stylesheet =
    version: builtinStyle: extra:
    writeText "sequoia-gtk${version}.css" (
      ''
        @import url("resource:///org/gtk/libgtk/theme/${builtinStyle}");
      ''
      + overrides extra
    );
  variant = lib.optionalString scheme.dark "-dark";
  gtk3 = stylesheet "3" "Adwaita/gtk${variant}.css" ./gtk3.css;
  gtk4 = stylesheet "4" "Default/Default${variant}.css" ./gtk4.css;
  # Keep libadwaita's base stylesheet and its high-contrast appearance.
  gtk4User = writeText "sequoia-gtk4-user.css" ''
    @media (prefers-contrast: no-preference) {
      ${render (builtins.readFile ./libadwaita.css)}
      ${overrides ./gtk4.css}
    }
  '';
in
runCommand "sequoia-gtk" { passthru.themeName = gtkTheme; } ''
  theme="$out/share/themes/${gtkTheme}"
  install -Dm644 ${gtk3} "$theme/gtk-3.0/gtk.css"
  install -Dm644 ${gtk4} "$theme/gtk-4.0/gtk.css"
  install -Dm644 ${gtk4User} "$out/share/sequoia/gtk-4.0/gtk.css"
  ln -s ${buttons}/icons "$out/share/sequoia/gtk-4.0/buttons"
  for toolkit in gtk-3.0 gtk-4.0; do
    ln -s ${buttons}/icons "$theme/$toolkit/buttons"
    ${lib.optionalString scheme.dark ''ln -s gtk.css "$theme/$toolkit/gtk-dark.css"''}
  done
''

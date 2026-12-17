{
  lib,
  theme ? null,
}:

let
  # A data-only ES module is importable by ordinary Qt, Quickshell and Nix.
  data = builtins.fromJSON (
    lib.removePrefix "export default " (builtins.readFile ./quickshell/design/Appearance.mjs)
  );
  schemeName = if theme != null then theme else data.defaultScheme;
  channel = color: offset: lib.fromHexString (builtins.substring offset 2 color);
  hasAlpha = color: builtins.stringLength color == 9;
  rgb = color: builtins.substring (if hasAlpha color then 3 else 1) 6 color;
  alpha = color: if hasAlpha color then channel color 1 else 255;
  channels = [
    0
    2
    4
  ];
in
{
  inherit (data) fonts metrics;
  scheme = data.schemes.${schemeName};

  # Qt uses #AARRGGBB. CSS uses #RRGGBBAA and KConfig stores comma-separated channels.
  cssColor =
    color: "#${rgb color}" + lib.optionalString (hasAlpha color) (builtins.substring 1 2 color);
  kconfigRgb =
    color: lib.concatMapStringsSep "," (offset: toString (channel (rgb color) offset)) channels;
  colorAlpha = alpha;

  # Resolve a translucent color for a theme role that requires an opaque RGB value.
  composite =
    foreground: background:
    let
      opacity = alpha foreground;
      blend =
        offset:
        let
          fg = channel (rgb foreground) offset;
          bg = channel (rgb background) offset;
          value = builtins.div (fg * opacity + bg * (255 - opacity) + 127) 255;
        in
        lib.fixedWidthString 2 "0" (lib.toHexString value);
    in
    "#${lib.concatMapStrings blend channels}";
}

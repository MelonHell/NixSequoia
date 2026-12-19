{
  appearance,
  lib,
  python3,
  runCommand,
  writeText,
}:

let
  inherit (appearance) composite;
  inherit (appearance.scheme.palette)
    state
    surface
    system
    text
    ;
  active = {
    close = system.red;
    minimize = system.yellow;
    maximize = system.green;
    restore = system.green;
  };
  inactive = composite text.tertiaryLabel surface.toolbar;
  buttons = lib.mapAttrs (_: color: {
    active = color;
    inherit inactive;
    hover = composite state.hover color;
    hover-inactive = composite state.hover inactive;
    pressed = composite state.pressed color;
    deactivated = composite state.strongBorder surface.toolbar;
    deactivated-inactive = composite state.border surface.toolbar;
  }) active;
  colors = writeText "sequoia-window-button-colors.json" (
    builtins.toJSON {
      inherit buttons;
      glyphs = {
        close = "#990200";
        minimize = "#985600";
        maximize = "#006300";
        restore = "#006300";
        inactive = "#3C3C3C";
      };
      rim = if appearance.scheme.dark then "#1AFFFFFF" else "#29000000";
    }
  );
in
runCommand "sequoia-window-buttons"
  {
    nativeBuildInputs = [ python3 ];
    passthru.states = builtins.mapAttrs (_: builtins.attrNames) buttons;
  }
  ''
    python ${./generate.py} ${colors} "$out"
  ''

{
  lib,
  python3,
  resvg,
  libicns,
  dejavu_fonts,
  writeShellApplication,
  fontPath ? "${dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf",
}:

let
  py = python3.withPackages (ps: [ ps.pillow ]);
in
writeShellApplication {
  name = "sequoia-make-icon";
  runtimeInputs = [
    py
    resvg
    libicns
  ];
  text = ''
    export SEQUOIA_ICON_FONT="''${SEQUOIA_ICON_FONT:-${fontPath}}"
    exec ${py}/bin/python3 ${./make_icon.py} "$@"
  '';
  meta = {
    description = "Procedural macOS Sequoia / Tahoe squircle app icon generator";
    platforms = lib.platforms.linux;
  };
}

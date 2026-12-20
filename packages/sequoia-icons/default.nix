{
  lib,
  runCommand,
  writeText,
  python3,
  resvg,
  libicns,
  gtk3,
  dejavu_fonts,
  themeName,
  style ? "sequoia",
  dark ? true,
  inherits,
  baseThemeDirs,
  darkAppsDir ? null,
  overrides ? { },
  autoWrapMissing ? false,
  scanDirs ? [ ],
  autoWrapExclude ? [ ],
  fontPath ? "${dejavu_fonts}/share/fonts/truetype/DejaVuSans-Bold.ttf",
}:

let
  py = python3.withPackages (ps: [ ps.pillow ]);
  manifest = writeText "sequoia-icons-manifest.json" (
    builtins.toJSON {
      inherit
        themeName
        style
        dark
        inherits
        baseThemeDirs
        darkAppsDir
        overrides
        autoWrapMissing
        scanDirs
        autoWrapExclude
        ;
    }
  );
in
runCommand "sequoia-icons"
  {
    nativeBuildInputs = [
      py
      resvg
      libicns
      gtk3
    ];
    passthru = {
      inherit themeName style;
    };
  }
  ''
    export SEQUOIA_ICON_FONT="${fontPath}"
    export PYTHONPATH="${./.}"
    ${py}/bin/python3 ${./.}/builder.py ${manifest} "$out"
    gtk-update-icon-cache --quiet --force "$out/share/icons/${themeName}"
  ''

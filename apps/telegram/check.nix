{
  callPackage,
  lib,
  python3,
  runCommand,
}:

let
  appearance = import ../../appearance.nix { inherit lib; };
  theme = callPackage ./theme.nix { inherit appearance; };
in
runCommand "check-sequoia-telegram-theme"
  {
    nativeBuildInputs = [ (python3.withPackages (ps: [ ps.pillow ])) ];
  }
  ''
    python3 - ${theme}/share/themes/Sequoia.tdesktop-theme "${appearance.scheme.palette.surface.content}" <<'PY'
    import re
    import sys
    from zipfile import ZipFile

    from PIL import Image

    with ZipFile(sys.argv[1]) as theme:
        palette = theme.read("colors.tdesktop-theme").decode("utf-8")
        roles = re.findall(r"(?m)^([A-Za-z][A-Za-z0-9]*):", palette)
        assert len(roles) == len(set(roles)) == 467
        with theme.open("tiled.png") as png, Image.open(png) as image:
            assert (image.format, image.mode, image.size) == ("PNG", "RGB", (8, 8))
            expected = tuple(bytes.fromhex(sys.argv[2][1:]))
            assert set(image.get_flattened_data()) == {expected}
    PY
    touch "$out"
  ''

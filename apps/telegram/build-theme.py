import json
import re
import struct
import sys
import zlib
import zipfile
from pathlib import Path

NIGHT_PALETTE_ROLES = 467


def solid_png(color, size=8):
    if not re.fullmatch(r"#[0-9A-Fa-f]{6}", color):
        raise ValueError(f"Invalid background color: {color}")
    pixel = bytes.fromhex(color[1:])
    rows = (b"\x00" + pixel * size) * size

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))

    header = struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(rows))
        + chunk(b"IEND", b"")
    )


def main(base, colors, background, output):
    palette_name = "colors.tdesktop-theme"
    with zipfile.ZipFile(base) as archive:
        palette = archive.read(palette_name).decode("utf-8")

    upstream_roles = set(re.findall(r"(?m)^([A-Za-z][A-Za-z0-9]*):", palette))
    if len(upstream_roles) != NIGHT_PALETTE_ROLES:
        raise ValueError(
            f"AyuGram night.tdesktop-theme has {len(upstream_roles)} roles "
            f"instead of {NIGHT_PALETTE_ROLES}; review the Sequoia overrides"
        )

    # Keep upstream roles and definition order so the app can resolve aliases.
    for key, color in json.loads(Path(colors).read_text()).items():
        if not re.fullmatch(r"#[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?", color):
            raise ValueError(f"Invalid Telegram color for {key}: {color}")
        palette, count = re.subn(rf"(?m)^{re.escape(key)}: [^;]+;", f"{key}: {color};", palette)
        if count != 1:
            raise ValueError(f"Expected one definition of {key}, found {count}")

    with zipfile.ZipFile(output, "w") as archive:
        archive.writestr(zipfile.ZipInfo(palette_name), palette)
        archive.writestr(zipfile.ZipInfo("tiled.png"), solid_png(background))


if __name__ == "__main__":
    main(*sys.argv[1:])

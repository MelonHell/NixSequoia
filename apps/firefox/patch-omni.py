"""Add Sequoia's stylesheets and window buttons to Firefox's resource archives."""

import io
import json
import re
import struct
import sys
import zipfile
from pathlib import Path, PurePosixPath


STYLESHEET = "chrome/browser/skin/classic/browser/browser.css"
BROWSER_SKIN = PurePosixPath(STYLESHEET).parent
END_RECORD = struct.Struct("<4s4H2IH")
SVG_URL = re.compile(rb'url\("(sequoia-buttons|chromefox-icons)/([a-z0-9-]+\.svg)"\)')


def open_omni(path):
    # Mozilla's optimized ZIP puts the directory and a copy of the end
    # record before the file entries. Give zipfile a directory at EOF.
    archive = path.read_bytes()
    if archive[4:8] != b"PK\x01\x02":
        return zipfile.ZipFile(io.BytesIO(archive))

    record = list(END_RECORD.unpack_from(archive, len(archive) - END_RECORD.size))
    signature, _, _, _, _, size, offset, comment_size = record
    if signature != b"PK\x05\x06" or offset != 4 or comment_size:
        raise ValueError(f"Unexpected Firefox omnijar layout in {path}")

    directory = archive[offset:offset + size]
    record[6] = len(archive)
    return zipfile.ZipFile(io.BytesIO(archive + directory + END_RECORD.pack(*record)))


def read_icons(stylesheet, inventory, directories):
    references = {
        (directory.decode("ascii"), name.decode("ascii"))
        for directory, name in SVG_URL.findall(stylesheet)
    }
    entries = {(directory, name) for directory, names in inventory.items() for name in names}
    if entries != references:
        missing = sorted(references - entries)
        unused = sorted(entries - references)
        raise ValueError(f"Firefox SVG inventory differs from CSS. Missing: {missing}; unused: {unused}")

    return {
        str(BROWSER_SKIN / directory / name): (directories[directory] / name).read_bytes()
        for directory, name in sorted(entries)
    }


def patch_omni(path, stylesheets, icons):
    output = path.with_suffix(".sequoia")
    with open_omni(path) as original:
        missing = stylesheets.keys() - set(original.namelist())
        if missing:
            raise ValueError(f"Firefox moved {', '.join(sorted(missing))}; update the Sequoia theme")
        existing = icons.keys() & set(original.namelist())
        if existing:
            raise ValueError(f"Firefox archive already contains {', '.join(sorted(existing))}")

        if STYLESHEET in stylesheets:
            original_css = original.read(STYLESHEET)
            if b'@import url("chrome://browser/skin/browser-shared.css");' not in original_css:
                raise ValueError(f"Firefox changed {STYLESHEET}; update the Sequoia theme")

        rules = {name: Path(filename).read_bytes() for name, filename in stylesheets.items()}
        with zipfile.ZipFile(output, "w") as patched:
            for entry in original.infolist():
                contents = original.read(entry)
                if entry.filename in rules:
                    contents += b"\n" + rules[entry.filename]
                clean = zipfile.ZipInfo(entry.filename, date_time=entry.date_time)
                clean.compress_type = entry.compress_type
                clean.external_attr = entry.external_attr
                patched.writestr(clean, contents)
            for entry, contents in icons.items():
                patched.writestr(zipfile.ZipInfo(entry), contents)
    output.replace(path)


if __name__ == "__main__":
    directory, manifest, assets, chromefox_icons = map(Path, sys.argv[1:])
    resources = json.loads(manifest.read_bytes())
    chrome = Path(resources["archives"]["browser/omni.ja"][STYLESHEET]).read_bytes()
    icons = read_icons(chrome, resources["icons"], {
        "sequoia-buttons": assets,
        "chromefox-icons": chromefox_icons,
    })
    for archive, stylesheets in resources["archives"].items():
        patch_omni(directory / archive, stylesheets, icons if STYLESHEET in stylesheets else {})

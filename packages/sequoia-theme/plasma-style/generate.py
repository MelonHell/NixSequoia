"""Install the style and its translucent aliases into an output directory."""

import gzip
from pathlib import Path
from shutil import copyfile
import sys
from xml.etree.ElementTree import tostring

from surfaces import surface
from widgets import bar_meter, busywidget, button, lineedit, scrollbar, viewitem


SOURCE = Path(__file__).resolve().parent


def write(root, name, document):
    path = root / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(gzip.compress(tostring(document, encoding="utf-8"), mtime=0))


def main(root):
    root.mkdir(parents=True, exist_ok=True)
    copyfile(SOURCE / "metadata.json", root / "metadata.json")
    for path, kind in (("dialogs/background.svgz", "dialog"), ("widgets/tooltip.svgz", "tooltip")):
        write(root, path, surface(kind, solid=False))
        write(root, "solid/" + path, surface(kind, solid=True))
        alias = root / "translucent" / path
        alias.parent.mkdir(parents=True, exist_ok=True)
        alias.unlink(missing_ok=True)
        alias.symlink_to("../../" + path)
    for name, build in (
        ("bar_meter_horizontal", bar_meter), ("busywidget", busywidget), ("button", button),
        ("lineedit", lineedit), ("scrollbar", scrollbar), ("viewitem", viewitem),
    ):
        write(root, f"widgets/{name}.svgz", build())


if __name__ == "__main__":
    main(Path(sys.argv[1]))

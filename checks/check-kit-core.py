"""Check that the files listed in design/core.list can load where Quickshell and the Sequoia plugins do not exist."""

import re
import sys
from pathlib import Path

IMPORT = re.compile(r"^\s*import\s+([A-Za-z][\w.]*)", re.MULTILINE)
ALLOWED = {"QtQuick", "QtQuick.Controls.Basic", "QtQuick.Layouts", "QtQuick.Shapes"}
RELATIVE = re.compile(r'^\s*import\s+"([^"]+)"', re.MULTILINE)


def main(design):
    design = Path(design)
    core = [line.strip() for line in (design / "core.list").read_text().splitlines() if line.strip() and not line.startswith("#")]
    qmldir = (design / "qmldir").read_text()
    types = {path.stem for path in design.glob("*.qml")}
    own = {Path(name).stem for name in core}
    for name in core:
        text = (design / name).read_text()
        foreign = sorted(set(IMPORT.findall(text)) - ALLOWED)
        if foreign:
            sys.exit(f"design/{name} is in the kit core and imports {', '.join(foreign)}; only {', '.join(sorted(ALLOWED))} are allowed")
        for target in RELATIVE.findall(text):
            if target not in core:
                sys.exit(f"design/{name} imports {target}, which is not in the kit core")
        outside = sorted({word for word in re.findall(r"\b[A-Z]\w*", text) if word in types - own})
        if outside:
            sys.exit(f"design/{name} is in the kit core but uses {', '.join(outside)}, which is not")
        if name.endswith(".qml") and f" {name}" not in qmldir:
            sys.exit(f"design/{name} is in the kit core but not in design/qmldir")
    print("kit core:", *core, sep="\n  ")


main(*sys.argv[1:])

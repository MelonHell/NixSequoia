"""Check that the QML plasmashell loads at runtime does not import Quickshell."""

import re
import sys
from pathlib import Path

FORBIDDEN = re.compile(r"^\s*import\s+(Quickshell|qs)\b", re.MULTILINE)
RELATIVE = re.compile(r'^\s*import\s+"([^"]+)"', re.MULTILINE)


def main(root, entry):
    root = Path(root).resolve()
    design = root / "design"
    entry = root / entry
    # Types resolve from the entry's own directory and from design/.
    types = {path.stem: path for directory in (design, entry.parent) for path in directory.glob("*.qml")}
    queue = [entry]
    seen = set()
    while queue:
        path = queue.pop()
        if path in seen:
            continue
        seen.add(path)
        text = path.read_text()
        if FORBIDDEN.search(text):
            sys.exit(f"{path.relative_to(root)} is loaded by plasmashell and must not import Quickshell or qs.*")
        for target in RELATIVE.findall(text):
            resolved = (path.parent / target).resolve()
            if resolved.suffix == ".mjs":
                queue.append(resolved)
            elif resolved != design:
                sys.exit(f"{path.relative_to(root)} imports {target}: plasmashell may only load design/")
        queue += [types[name] for name in set(re.findall(r"\b[A-Z]\w*", text)) if name in types]
    print("loaded by plasmashell:", *sorted(str(path.relative_to(root)) for path in seen), sep="\n  ")


main(*sys.argv[1:])

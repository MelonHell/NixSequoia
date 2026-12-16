"""Generate individual button icons and KWin's named SVG groups."""

import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


GLYPHS = {
    "close": "M5.25 5.25L10.75 10.75 M10.75 5.25L5.25 10.75",
    "minimize": "M4.75 8H11.25",
    "maximize": "M4.75 7.25V4.75H7.25 M8.75 11.25H11.25V8.75",
    "restore": "M4.75 7H9V11.25H4.75Z M7 4.75H11.25V9",
}
SIZE = 16


def draw_button(parent, fill, glyph, ink):
    ET.SubElement(parent, "circle", cx="8", cy="8", r="8", fill=fill)
    if glyph:
        ET.SubElement(
            parent,
            "path",
            d=glyph,
            fill="none",
            stroke=ink,
            attrib={
                "stroke-width": "1.35",
                "stroke-linecap": "round",
                "stroke-linejoin": "round",
            },
        )


def svg(width=SIZE):
    return ET.Element("svg", xmlns="http://www.w3.org/2000/svg", viewBox=f"0 0 {width} {SIZE}")


def write_svg(root, path):
    ET.indent(root)
    ET.ElementTree(root).write(path, encoding="utf-8", xml_declaration=True)


def generate(output, colors):
    icons = output / "icons"
    kwin = output / "kwin"
    icons.mkdir(parents=True)
    kwin.mkdir(parents=True)

    for button, glyph in GLYPHS.items():
        states = colors["buttons"][button]
        sprite = svg(SIZE * len(states))
        for column, (state, fill) in enumerate(states.items()):
            icon = svg()
            symbol = glyph if state in ("hover", "hover-inactive", "pressed") else None
            draw_button(icon, fill, symbol, colors["glyph"])
            write_svg(icon, icons / f"{button}-{state}.svg")

            # Keep the element rendered by QSvgRenderer in its own local viewport.
            cell = ET.SubElement(sprite, "g", transform=f"translate({column * SIZE} 0)")
            group = ET.SubElement(cell, "g", id=state)
            group.extend(icon)

        write_svg(sprite, kwin / f"{button}.svg")


if __name__ == "__main__":
    palette, output = map(Path, sys.argv[1:])
    generate(output, json.loads(palette.read_bytes()))

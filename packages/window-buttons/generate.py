"""Generate individual button icons and KWin's named SVG groups."""

import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


# Exact geometry from macOS UI Kit (12x12 controls scaled to 16x16 viewBox).
GLYPHS = {
    "close": ("stroke", "M4.67 11.33L11.33 4.67 M11.33 11.33L4.67 4.67", "1.55"),
    "minimize": ("stroke", "M4.0 8.0H12.0", "1.8"),
    "maximize": ("fill", "M4.0 4.0L10.0 4.0L4.0 10.0Z M12.0 12.0L12.0 6.0L6.0 12.0Z", None),
    "restore": ("fill", "M7.5 7.5L3.3 7.5L7.5 3.3Z M8.5 8.5L12.7 8.5L8.5 12.7Z", None),
}
SIZE = 16


def split_argb(color):
    if len(color) == 9 and color.startswith("#"):
        return "#" + color[3:], f"{int(color[1:3], 16) / 255:.3f}"
    return color, "1"


def draw_button(parent, fill, glyph, ink, rim):
    ET.SubElement(parent, "circle", cx="8", cy="8", r="8", fill=fill)
    if rim:
        rim_rgb, rim_op = split_argb(rim)
        ET.SubElement(
            parent,
            "circle",
            cx="8",
            cy="8",
            r="7.65",
            fill="none",
            stroke=rim_rgb,
            attrib={"stroke-opacity": rim_op, "stroke-width": "0.7"},
        )
    if glyph:
        mode, path_d, stroke_w = glyph
        if mode == "fill":
            ET.SubElement(parent, "path", d=path_d, fill=ink)
        else:
            ET.SubElement(
                parent,
                "path",
                d=path_d,
                fill="none",
                stroke=ink,
                attrib={
                    "stroke-width": stroke_w,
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
    glyph_inks = colors["glyphs"]
    rim = colors.get("rim")

    for button, glyph in GLYPHS.items():
        states = colors["buttons"][button]
        sprite = svg(SIZE * len(states))
        for column, (state, fill) in enumerate(states.items()):
            icon = svg()
            symbol = glyph if state in ("hover", "hover-inactive", "pressed") else None
            ink = glyph_inks["inactive"] if state == "hover-inactive" else glyph_inks[button]
            draw_button(icon, fill, symbol, ink, rim)
            write_svg(icon, icons / f"{button}-{state}.svg")

            # Keep the element rendered by QSvgRenderer in its own local viewport.
            cell = ET.SubElement(sprite, "g", transform=f"translate({column * SIZE} 0)")
            group = ET.SubElement(cell, "g", id=state)
            group.extend(icon)

        write_svg(sprite, kwin / f"{button}.svg")


if __name__ == "__main__":
    palette, output = map(Path, sys.argv[1:])
    generate(output, json.loads(palette.read_bytes()))

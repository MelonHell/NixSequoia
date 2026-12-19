#!/usr/bin/env python3
"""Compose Sequoia widget artwork with optional attributed SVG fragments."""

import argparse
import json
import re
import xml.etree.ElementTree as ET

SVG = "http://www.w3.org/2000/svg"
XLINK = "http://www.w3.org/1999/xlink"
ET.register_namespace("", SVG)
ET.register_namespace("xlink", XLINK)

SIDES = ("left", "right", "top", "bottom")
CORNERS = ("topleft", "topright", "bottomleft", "bottomright")
ROLE = re.compile(r"@([A-Za-z][A-Za-z0-9]*)@")
PAINT_REFERENCE = re.compile(r"url\(\s*#([^\s)]+)\s*\)")


def svg(tag, **attributes):
    properties = {key.replace("_", "-"): str(value) for key, value in attributes.items()}
    return ET.Element(f"{{{SVG}}}{tag}", properties)


def rect(width, height, fill, opacity=1, *, x=0, y=0):
    return svg("rect", x=x, y=y, width=width, height=height, fill=fill, fill_opacity=opacity)


def frame_tiles(name, extent, rim, color, opacity=1, *, tension=(.55, .55), rotate_corners=False):
    yield name, rect(extent, extent, color, opacity)
    for side in SIDES:
        width, height = (rim, extent) if side in ("left", "right") else (extent, rim)
        yield f"{name}-{side}", rect(width, height, color, opacity)
    for side, angle in zip(CORNERS, (0, 90, 270, 180)):
        if tension is None:
            yield f"{name}-{side}", rect(rim, rim, color, opacity)
            continue
        x = rim if side.endswith("right") else 0
        y = rim if side.startswith("bottom") else 0
        transform = f"translate({x} {y}) scale({-1 if x else 1} {-1 if y else 1})"
        if rotate_corners:
            transform = f"rotate({angle} {rim / 2} {rim / 2})"
        start, end = tension
        path = f"M0 {rim} C0 {rim * (1 - start)} {rim * (1 - end)} 0 {rim} 0 L{rim} {rim}Z"
        yield f"{name}-{side}", svg(
            "path", d=path, transform=transform,
            fill=color, fill_opacity=opacity,
        )


def directions():
    # Crisp macOS SF open chevrons aligned on the 8-unit menu/tree icon grid.
    rotations = {
        "arrow-right": 0,
        "arrow-down": 90,
        "arrow-left": 180,
        "arrow-up": 270,
        "tree-plus": 0,
        "tree-minus": 90,
    }
    for direction, rotation in rotations.items():
        for state in ("normal", "focused", "pressed", "toggled", "disabled"):
            icon = svg("g")
            icon.append(rect(8, 8, "#000000", ".001"))
            glyph = svg(
                "path",
                d="M2.6 1.5 L5.6 4 L2.6 6.5",
                transform=f"rotate({rotation} 4 4)",
                fill="none",
                stroke="#@label@",
                stroke_opacity="@labelOpacity@",
                stroke_width="1.35",
                stroke_linecap="round",
                stroke_linejoin="round",
                opacity=".3" if state == "disabled" else "1",
            )
            icon.append(glyph)
            yield f"{direction}-{state}", icon


def tab_tiles():
    # Tabs reserve three units of padding around each end of the highlight.
    for state, color, opacity in (
        ("normal", "#ffffff", 0),
        ("focused", "#@hoverOverlay@", "@hoverOverlayOpacity@"),
        ("pressed", "#@pressedOverlay@", "@pressedOverlayOpacity@"),
        ("toggled", "#ffffff", ".15"),
    ):
        name = f"tab-{state}"
        yield name, rect(16, 8, color, opacity)
        for side in SIDES + CORNERS:
            tile = svg("g")
            width = 16 if side in ("top", "bottom") else 6
            tile.append(rect(width, 8, "none"))
            if side in ("top", "bottom"):
                tile.append(rect(16, 5, color, opacity, y=3 if side == "top" else 0))
            elif side in ("left", "right"):
                tile.append(rect(5, 8, color, opacity, x=1 if side == "left" else 0))
            else:
                x = 6 if side.endswith("right") else 0
                y = 8 if side.startswith("bottom") else 0
                tile.append(svg(
                    "path", d="M1 8 C1 5.23 3.23 3 6 3 V8Z",
                    transform=f"translate({x} {y}) scale({-1 if x else 1} {-1 if y else 1})",
                    fill=color, fill_opacity=opacity,
                ))
            yield f"{name}-{side}", tile


def linear_fill(ident, top, bottom):
    gradient = svg("linearGradient", id=ident, x1=0, y1=0, x2=0, y2=1)
    gradient.extend((svg("stop", offset=0, stop_color=top), svg("stop", offset=1, stop_color=bottom)))
    return gradient


def check_indicators():
    # Sequoia 14x14 checkbox (r=3.5) and radio (r=7) rendered cleanly on 16x16 grid for both dark and light schemes.
    for shape, outer, border, face in (
        ("checkbox", (4.0, 4.0), (3.5, 3.5), (3.2, 3.2)),
        ("radio", (8, 8), (7, 7), (6.5, 6.5)),
    ):
        for state in ("normal", "focused"):
            fill_token = "#@hoveredControlBackground@" if state == "focused" else "#@controlBackground@"
            contexts = ("", "menu-", "item-") if shape == "checkbox" else ("", "menu-")
            for prefix in contexts:
                icon = svg("g", transform="scale(2)")
                icon.append(svg(
                    "rect", width=16, height=16, rx=outer[0], ry=outer[1], fill="#000000", fill_opacity=".14",
                ))
                icon.append(svg(
                    "rect", x=1, y=1, width=14, height=14, rx=border[0], ry=border[1],
                    fill="#@separator@", fill_opacity="@separatorOpacity@",
                ))
                icon.append(svg(
                    "rect", x=1, y=1, width=14, height=14, rx=border[0], ry=border[1], fill=fill_token,
                ))
                icon.append(svg(
                    "rect", x=1.5, y=1.5, width=13, height=13, rx=face[0], ry=face[1],
                    fill="none", stroke="#ffffff", stroke_opacity=".12", stroke_width="0.6",
                ))
                yield f"{prefix}{shape}-{state}", icon


def slider_track():
    yield "slider-tick-normal", rect(5, 1, "#5a5a5a")
    for state, radius, color, opacity in (
        ("normal", 9, "#000000", ".35"),
        ("toggled", 8, "#@controlAccent@", 1),
        ("toggled-inactive", 8, "#@controlAccent@", ".5"),
    ):
        name = f"slider-{state}"
        for ident, tile in frame_tiles(name, 16, radius, color, opacity, tension=(.554, .554)):
            if ident.rsplit("-", 1)[-1] in ("left", "right") + CORNERS:
                yield ident, tile


def scrollbar():
    # The remaining thumb tiles keep their asymmetric end geometry.
    for state, side, color, opacity in (
        ("normal", "left", "#8e8e8e", ".5"),
        ("normal", "right", "#8e8e8e", ".5"),
        ("focused", "right", "#b3b3b3", 1),
    ):
        tile = svg("g", opacity=opacity)
        thumb_x, margin_x = (4, 0) if side == "left" else (0, 4)
        tile.append(rect(2, 2, "#000000", ".04", x=margin_x, y=1))
        tile.append(rect(2, 5, color, x=thumb_x))
        yield f"scrollbarslider-{state}-{side}", tile


def artwork():
    yield from directions()
    yield from tab_tiles()
    yield from check_indicators()
    yield from slider_track()
    yield from scrollbar()
    yield from frame_tiles("menuitem-normal", 8, 8, "#@activeSelectionBackground@", tension=(0, 1))
    for state, color, opacity in (
        ("focused", "#@hoverOverlay@", "@hoverOverlayOpacity@"),
        ("pressed", "#@activeSelectionBackground@", 1),
        ("toggled", "#@inactiveSelectionBackground@", 1),
    ):
        for ident, tile in frame_tiles(f"itemview-{state}", 8, 4, color, opacity, tension=(0, 1), rotate_corners=True):
            # Keep the selected-row corners that differ at larger render sizes.
            if state == "focused" or ident.rsplit("-", 1)[-1] not in CORNERS:
                yield ident, tile

    yield from frame_tiles("progress-normal", 32, 6, "#000000", ".35")
    yield from frame_tiles("progress-pattern-normal", 32.5, 7.5, "#@accentFill@", tension=(8 / 15, 8 / 15))
    yield from frame_tiles("tooltip-normal", 48, 6, "#@popoverBackground@", ".75", tension=(.554, .554))

    for state in ("normal", "focused"):
        for ident, tile in frame_tiles(f"dock-{state}", 30, 5, "#000000", ".15", tension=None):
            yield ident, rect(30, 30, "#@sidebarBackground@") if ident == f"dock-{state}" else tile

    # A toolbar uses separate bottom-rule tiles. Leave the original rule in place.
    for state, background in (("normal", "toolbarBackground"), ("normal-inactive", "secondaryBackground")):
        for side, height in (("", 24), ("-left", 24), ("-right", 24), ("-top", 4), ("-topleft", 4), ("-topright", 4)):
            color, opacity = f"#@{background}@", f"@{background}Opacity@"
            if side == "-topleft" and state == "normal":
                yield f"toolbar-{state}{side}", svg("path", d="M.187 0 H32 V4 H0 V.37Z", fill=color, fill_opacity=opacity)
            else:
                yield f"toolbar-{state}{side}", rect(32, height, color, opacity)

    for element, size, color in (
        ("window-normal", 30, "#@windowBackground@"),
        ("dialog-normal", 30, "#@windowBackground@"),
        ("menu-normal", 48, "#@menuBackground@"),
        ("lineedit-normal", 32, "#@contentBackground@"),
        ("lineedit-focused", 32, "#@contentBackground@"),
        ("tlineedit-focused", 32, "#@contentBackground@"),
        ("button-normal", 32, "#@controlBackground@"),
        ("button-focused", 32, "#@hoveredControlBackground@"),
        ("button-pressed", 32, "#@pressedControlBackground@"),
        ("button-toggled-inactive", 32, "#@pressedControlBackground@"),
    ):
        yield element, rect(size, size, color)


def authored():
    root = svg("svg", width=1450, height=1338, version="1.1")
    for slot, (ident, tile) in enumerate(artwork()):
        frame = svg("g", id=ident, transform=f"translate({800 + slot % 12 * 52}, {slot // 12 * 52})")
        frame.append(tile)
        root.append(frame)
    return root


def apply_palette(element, palette):
    for node in element.iter():
        for name, value in node.attrib.items():
            node.set(name, ROLE.sub(lambda role: palette[role[1]], value))


def validate_ids(root):
    ids = set()
    for item in root.iter():
        ident = item.get("id")
        if ident is not None:
            if ident in ids:
                raise ValueError(f"duplicate SVG id: {ident}")
            ids.add(ident)
    for item in root.iter():
        for name, value in item.attrib.items():
            refs = PAINT_REFERENCE.findall(value)
            if name in (f"{{{XLINK}}}href", "href") and value.startswith("#"):
                refs.append(value[1:])
            missing = set(refs) - ids
            if missing:
                raise ValueError(f"missing SVG references: {', '.join(sorted(missing))}")
    return ids


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=argparse.FileType("wb"))
    parser.add_argument("--compatibility", type=argparse.FileType("rb"))
    parser.add_argument("--palette", type=argparse.FileType("r"))
    args = parser.parse_args()

    root = authored()
    authored_ids = validate_ids(root)
    palette = json.load(args.palette) if args.palette else None
    if palette is not None:
        apply_palette(root, palette)
    if args.compatibility:
        compatibility = ET.parse(args.compatibility).getroot()
        overlap = authored_ids & validate_ids(compatibility)
        if overlap:
            raise ValueError(f"compatibility redefines authored SVG ids: {', '.join(sorted(overlap))}")
        if palette is not None:
            apply_palette(compatibility, palette)
        root.insert(0, ET.Comment("Compatibility artwork from MacSequoia-kde by Vince Liuice, see Kvantum-LICENSE."))
        root[1:1] = list(compatibility)

    ET.ElementTree(root).write(args.target, encoding="utf-8", xml_declaration=True)


if __name__ == "__main__":
    main()

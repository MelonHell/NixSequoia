#!/usr/bin/env python3
"""Procedurally generate the complete Sequoia Kvantum SVG theme from palette tokens."""

import argparse
import json
import re
import xml.etree.ElementTree as ET

SVG = "http://www.w3.org/2000/svg"
ET.register_namespace("", SVG)

SIDES = ("left", "right", "top", "bottom")
CORNERS = ("topleft", "topright", "bottomleft", "bottomright")
ROLE = re.compile(r"@([A-Za-z][A-Za-z0-9]*)@")
PAINT_REFERENCE = re.compile(r"url\(\s*#([^\s)]+)\s*\)")


def svg(tag, **attributes):
    properties = {key.replace("_", "-"): str(value) for key, value in attributes.items()}
    return ET.Element(f"{{{SVG}}}{tag}", properties)


def rect(width, height, fill, opacity=1, *, x=0, y=0, rx=None, ry=None):
    attrs = {"x": x, "y": y, "width": width, "height": height, "fill": fill, "fill_opacity": opacity}
    if rx is not None:
        attrs["rx"] = rx
        attrs["ry"] = rx if ry is None else ry
    return svg("rect", **attrs)


def frame_tiles(name, extent, rim, color, opacity=1, *, tension=(0.55, 0.55), rotate_corners=False):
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
            "path",
            d=path,
            transform=transform,
            fill=color,
            fill_opacity=opacity,
        )


def bordered_box(
    name,
    extent,
    rim,
    fill,
    fill_op=1,
    *,
    border="#@separator@",
    border_op="@separatorOpacity@",
    border_w=1,
    radius=5,
    inset=0,
    halo=None,
    halo_op=0,
    top_highlight=0,
    include_center=True,
):
    """Build a crisp 9-slice rounded box with optional outer focus halo and top specular bevel."""
    r = min(radius, max(0, rim - inset))
    inner_r = max(0, r - border_w)

    if include_center:
        yield name, rect(extent, extent, fill, fill_op)

    for side in SIDES:
        w, h = (rim, extent) if side in ("left", "right") else (extent, rim)
        tile = svg("g")
        tile.append(rect(w, h, "none"))
        if halo and inset > 0:
            if side == "left":
                tile.append(rect(inset, h, halo, halo_op, x=0))
            elif side == "right":
                tile.append(rect(inset, h, halo, halo_op, x=w - inset))
            elif side == "top":
                tile.append(rect(w, inset, halo, halo_op, y=0))
            else:
                tile.append(rect(w, inset, halo, halo_op, y=h - inset))

        if side == "left":
            if fill != "none":
                tile.append(rect(w - inset, h, fill, fill_op, x=inset))
            if border and border_w > 0:
                tile.append(rect(border_w, h, border, border_op, x=inset))
        elif side == "right":
            if fill != "none":
                tile.append(rect(w - inset, h, fill, fill_op, x=0))
            if border and border_w > 0:
                tile.append(rect(border_w, h, border, border_op, x=w - inset - border_w))
        elif side == "top":
            if fill != "none":
                tile.append(rect(w, h - inset, fill, fill_op, y=inset))
            if border and border_w > 0:
                tile.append(rect(w, border_w, border, border_op, y=inset))
            if top_highlight > 0:
                tile.append(rect(w, 1, "#ffffff", top_highlight, y=inset + border_w))
        else:
            if fill != "none":
                tile.append(rect(w, h - inset, fill, fill_op, y=0))
            if border and border_w > 0:
                tile.append(rect(w, border_w, border, border_op, y=h - inset - border_w))
        yield f"{name}-{side}", tile

    for corner in CORNERS:
        flip_x = corner.endswith("right")
        flip_y = corner.startswith("bottom")
        tx = rim if flip_x else 0
        ty = rim if flip_y else 0
        tf = f"translate({tx} {ty}) scale({-1 if flip_x else 1} {-1 if flip_y else 1})"
        tile = svg("g")
        tile.append(rect(rim, rim, "none"))
        inner = svg("g", transform=tf)

        if halo and inset > 0:
            hr = r + inset
            halo_d = (
                f"M0 {rim} V{hr} A{hr} {hr} 0 0 1 {hr} 0 H{rim} V{inset} "
                f"H{inset + r} A{r} {r} 0 0 0 {inset} {inset + r} V{rim} Z"
            )
            inner.append(svg("path", d=halo_d, fill=halo, fill_opacity=halo_op))

        if fill != "none":
            if r > 0:
                fill_d = f"M{inset} {rim} V{inset + r} A{r} {r} 0 0 1 {inset + r} {inset} H{rim} V{rim} Z"
            else:
                fill_d = f"M{inset} {inset} H{rim} V{rim} H{inset} Z"
            inner.append(svg("path", d=fill_d, fill=fill, fill_opacity=fill_op))

        if border and border_w > 0:
            if r > 0:
                b_d = (
                    f"M{inset} {rim} V{inset + r} A{r} {r} 0 0 1 {inset + r} {inset} H{rim} "
                    f"V{inset + border_w} H{inset + border_w + inner_r} "
                    f"A{inner_r} {inner_r} 0 0 0 {inset + border_w} {inset + border_w + inner_r} "
                    f"V{rim} Z"
                )
            else:
                b_d = (
                    f"M{inset} {rim} V{inset} H{rim} V{inset + border_w} "
                    f"H{inset + border_w} V{rim} Z"
                )
            inner.append(svg("path", d=b_d, fill=border, fill_opacity=border_op))

        if top_highlight > 0 and not flip_y and inner_r > 0:
            hi_r = max(0, inner_r - 0.5)
            hi_y = inset + border_w + 0.5
            hi_x = inset + border_w + 0.5
            inner.append(
                svg(
                    "path",
                    d=f"M{hi_x} {hi_y + hi_r} A{hi_r} {hi_r} 0 0 1 {hi_x + hi_r} {hi_y} H{rim}",
                    fill="none",
                    stroke="#ffffff",
                    stroke_opacity=top_highlight,
                    stroke_width=0.9,
                )
            )
        tile.append(inner)
        yield f"{name}-{corner}", tile


def shadow_tiles(prefix, depth):
    """Soft outer drop shadow tiles + Kvantum shadow depth hints."""
    yield f"{prefix}-hint-top", rect(2, depth, "#b74aff")
    yield f"{prefix}-hint-bottom", rect(2, depth, "#b74aff")
    yield f"{prefix}-hint-left", rect(depth, 2, "#b74aff")
    yield f"{prefix}-hint-right", rect(depth, 2, "#b74aff")

    for side in SIDES:
        w, h = (depth, 16) if side in ("left", "right") else (16, depth)
        tile = svg("g")
        tile.append(rect(w, h, "none"))
        op = ".20" if side == "bottom" else ".10" if side in ("left", "right") else ".06"
        if side == "top":
            tile.append(rect(w, max(1, depth - 2), "#000000", op, y=2))
        elif side == "bottom":
            tile.append(rect(w, depth, "#000000", op, y=0))
        elif side == "left":
            tile.append(rect(max(1, depth - 1), h, "#000000", op, x=1))
        else:
            tile.append(rect(max(1, depth - 1), h, "#000000", op, x=0))
        yield f"{prefix}-{side}", tile

    for corner in CORNERS:
        tile = svg("g")
        tile.append(rect(depth, depth, "none"))
        op = ".14" if corner.startswith("bottom") else ".06"
        cx = depth if corner.endswith("left") else 0
        cy = depth if corner.startswith("top") else 0
        tile.append(svg("circle", cx=cx, cy=cy, r=depth * 0.75, fill="#000000", fill_opacity=op))
        yield f"{prefix}-{corner}", tile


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

    for direction, rotation in (("right", 0), ("down", 90), ("left", 180), ("up", 270)):
        for state in ("normal", "focused", "disabled"):
            icon = svg("g")
            icon.append(rect(8, 8, "#000000", ".001"))
            icon.append(
                svg(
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
            )
            yield f"flat-arrow-{direction}-{state}", icon

    for state in ("normal", "disabled"):
        icon = svg("g")
        icon.append(rect(8, 8, "#000000", ".001"))
        icon.append(
            svg(
                "path",
                d="M2.6 1.5 L5.6 4 L2.6 6.5",
                fill="none",
                stroke="#@label@",
                stroke_opacity="@labelOpacity@",
                stroke_width="1.35",
                stroke_linecap="round",
                stroke_linejoin="round",
                opacity=".3" if state == "disabled" else "1",
            )
        )
        yield f"arrow-menu-{state}", icon

    for name, path_d in (("arrow-minus", "M2 4 H6"), ("arrow-plus", "M2 4 H6 M4 2 V6")):
        for state in ("normal", "focused", "pressed", "toggled", "disabled"):
            icon = svg("g")
            icon.append(rect(8, 8, "#000000", ".001"))
            icon.append(
                svg(
                    "path",
                    d=path_d,
                    fill="none",
                    stroke="#@label@",
                    stroke_opacity="@labelOpacity@",
                    stroke_width="1.35",
                    stroke_linecap="round",
                    opacity=".3" if state == "disabled" else "1",
                )
            )
            yield f"{name}-{state}", icon


def tab_tiles():
    # Flat macOS Finder-style tab strip: recessed inactive tabs, toolbar-toned active tab,
    # crisp 1px top/bottom hairlines and subtle vertical dividers.
    for state, color, opacity, divider in (
        ("normal", "#@secondaryBackground@", 0.82, True),
        ("focused", "#@hoverOverlay@", "@hoverOverlayOpacity@", True),
        ("pressed", "#@pressedOverlay@", "@pressedOverlayOpacity@", False),
        ("toggled", "#@toolbarBackground@", 1, False),
    ):
        name = f"tab-{state}"
        yield name, rect(16, 8, color, opacity)
        for side in SIDES + CORNERS:
            tile = svg("g")
            width = 16 if side in ("top", "bottom") else 6
            tile.append(rect(width, 8, "none"))
            tile.append(rect(width, 8, color, opacity))
            if side in ("bottom", "bottomleft", "bottomright"):
                tile.append(rect(width, 1, "#@separator@", "@separatorOpacity@", y=7))
            if side in ("top", "topleft", "topright") and state == "toggled":
                tile.append(rect(width, 1, "#@separator@", "@separatorOpacity@", y=0))
            if divider and side in ("right", "topright", "bottomright"):
                tile.append(rect(1, 8, "#@separator@", "@separatorOpacity@", x=5))
            yield f"{name}-{side}", tile

    for state, bg_op, fg_op in (
        ("normal", 0, 0.65),
        ("focused", 0.14, 1.0),
        ("pressed", 0.24, 1.0),
        ("disabled", 0, 0.30),
    ):
        icon = svg("g")
        icon.append(rect(16, 16, "none"))
        if bg_op > 0:
            icon.append(svg("circle", cx=8, cy=8, r=7, fill="#@label@", fill_opacity=bg_op))
        icon.append(
            svg(
                "path",
                d="M5.3 5.3 L10.7 10.7 M10.7 5.3 L5.3 10.7",
                fill="none",
                stroke="#@label@",
                stroke_opacity=fg_op,
                stroke_width="1.45",
                stroke_linecap="round",
            )
        )
        yield f"tab-close-{state}", icon

    tear = svg("g")
    tear.append(rect(8, 16, "none"))
    tear.append(rect(2, 12, "#@separator@", "@separatorOpacity@", x=3, y=2, rx=1))
    yield "tab-tear", tear


def check_indicators():
    # Sequoia 14x14 checkbox (r=3.5) and radio (r=7) in all unchecked/checked/tristate variants.
    for shape, outer, border, face in (
        ("checkbox", (4.0, 4.0), (3.5, 3.5), (3.2, 3.2)),
        ("radio", (8, 8), (7, 7), (6.5, 6.5)),
    ):
        contexts = ("", "menu-", "item-") if shape == "checkbox" else ("", "menu-")
        for state in ("normal", "focused"):
            fill_token = "#@hoveredControlBackground@" if state == "focused" else "#@controlBackground@"
            for prefix in contexts:
                icon = svg("g", transform="scale(2)")
                icon.append(rect(16, 16, "#000000", ".14", rx=outer[0], ry=outer[1]))
                icon.append(rect(14, 14, "#@separator@", "@separatorOpacity@", x=1, y=1, rx=border[0], ry=border[1]))
                icon.append(rect(14, 14, fill_token, 1, x=1, y=1, rx=border[0], ry=border[1]))
                icon.append(
                    svg(
                        "rect",
                        x=1.5,
                        y=1.5,
                        width=13,
                        height=13,
                        rx=face[0],
                        ry=face[1],
                        fill="none",
                        stroke="#ffffff",
                        stroke_opacity=".12",
                        stroke_width="0.6",
                    )
                )
                yield f"{prefix}{shape}-{state}", icon

    def make_checked(shape, fill_color, glyph_kind):
        icon = svg("g", transform="scale(2)")
        r_out = 4.0 if shape == "checkbox" else 8
        r_in = 3.5 if shape == "checkbox" else 7
        icon.append(rect(16, 16, "#000000", ".18", rx=r_out))
        icon.append(rect(14, 14, fill_color, 1, x=1, y=1, rx=r_in))
        icon.append(
            svg(
                "rect",
                x=1.5,
                y=1.5,
                width=13,
                height=13,
                rx=max(1, r_in - 0.4),
                fill="none",
                stroke="#ffffff",
                stroke_opacity=".20",
                stroke_width="0.6",
            )
        )
        if glyph_kind == "check":
            icon.append(
                svg(
                    "path",
                    d="M4.4 8.3 L6.8 11.1 L11.6 4.7",
                    fill="none",
                    stroke="#@selectionForeground@",
                    stroke_width="1.9",
                    stroke_linecap="round",
                    stroke_linejoin="round",
                )
            )
        elif glyph_kind == "dash":
            icon.append(
                svg(
                    "path",
                    d="M4.5 8 H11.5",
                    fill="none",
                    stroke="#@selectionForeground@",
                    stroke_width="2.0",
                    stroke_linecap="round",
                )
            )
        else:
            icon.append(svg("circle", cx=8, cy=8, r=3, fill="#@selectionForeground@"))
        return icon

    for ident, color, kind in (
        ("checkbox-checked-normal", "#@accentFill@", "check"),
        ("checkbox-checked-normal-inactive", "#@inactiveSelectionBackground@", "check"),
        ("checkbox-tristate-normal", "#@accentFill@", "dash"),
        ("checkbox-tristate-normal-inactive", "#@inactiveSelectionBackground@", "dash"),
        ("menu-checkbox-checked-normal", "#@accentFill@", "check"),
        ("menu-checkbox-checked-focused", "#@controlAccent@", "check"),
        ("item-checkbox-checked-normal", "#@accentFill@", "check"),
        ("item-checkbox-checked-focused", "#@controlAccent@", "check"),
        ("item-checkbox-tristate-normal", "#@accentFill@", "dash"),
        ("item-checkbox-tristate-focused", "#@controlAccent@", "dash"),
        ("item-checkbox-tristate-inactive", "#@inactiveSelectionBackground@", "dash"),
    ):
        yield ident, make_checked("checkbox", color, kind)

    for ident, color in (
        ("radio-checked-normal", "#@accentFill@"),
        ("radio-checked-normal-inactive", "#@inactiveSelectionBackground@"),
        ("menu-radio-checked-normal", "#@accentFill@"),
        ("menu-radio-checked-focused", "#@controlAccent@"),
    ):
        yield ident, make_checked("radio", color, "dot")


def slider_and_controls():
    yield "slider-tick-normal", rect(5, 1, "#@secondaryLabel@", "@secondaryLabelOpacity@")
    for state, radius, color, opacity in (
        ("normal", 9, "#000000", ".32"),
        ("toggled", 8, "#@controlAccent@", 1),
        ("toggled-inactive", 8, "#@controlAccent@", ".5"),
    ):
        name = f"slider-{state}"
        for ident, tile in frame_tiles(name, 16, radius, color, opacity, tension=(0.554, 0.554)):
            if ident.rsplit("-", 1)[-1] in ("left", "right") + CORNERS:
                yield ident, tile

    # Sequoia circular 18x18 slider knob (both ticked and tickless variants).
    for variant in ("slidercursor", "slidercursor-tickless"):
        for state, fill, op in (
            ("normal", "#@documentText@", 1),
            ("focused", "#@documentText@", 1),
            ("pressed", "#@hoveredControlBackground@", 1),
            ("disabled", "#@tertiaryLabel@", 0.6),
        ):
            knob = svg("g")
            knob.append(rect(18, 18, "none"))
            knob.append(svg("circle", cx=9, cy=9.6, r=8.0, fill="#000000", fill_opacity=".28"))
            knob.append(svg("circle", cx=9, cy=9, r=7.8, fill=fill, fill_opacity=op))
            knob.append(
                svg(
                    "circle",
                    cx=9,
                    cy=9,
                    r=7.4,
                    fill="none",
                    stroke="#000000",
                    stroke_opacity=".18",
                    stroke_width="0.7",
                )
            )
            yield f"{variant}-{state}", knob

    # macOS Pop Up Button double-chevron accent badge (16x16 r=4 inside 18x18).
    combo = svg("g")
    combo.append(rect(18, 18, "none"))
    combo.append(rect(16, 16, "#000000", ".22", x=1, y=1.5, rx=4))
    combo.append(rect(16, 16, "#@accentFill@", 1, x=1, y=1, rx=4))
    combo.append(
        svg(
            "rect",
            x=1.5,
            y=1.5,
            width=15,
            height=15,
            rx=3.5,
            fill="none",
            stroke="#ffffff",
            stroke_opacity=".22",
            stroke_width="0.6",
        )
    )
    combo.append(
        svg(
            "path",
            d="M6.2 7.0 L9.0 4.3 L11.8 7.0 M6.2 11.0 L9.0 13.7 L11.8 11.0",
            fill="none",
            stroke="#@selectionForeground@",
            stroke_width="1.5",
            stroke_linecap="round",
            stroke_linejoin="round",
        )
    )
    yield "comboarrow-normal", combo

    # Spinbox arrows and separators.
    for kind, path_d in (
        ("up", "M3.0 7.0 L5.5 4.4 L8.0 7.0"),
        ("down", "M3.0 4.4 L5.5 7.0 L8.0 4.4"),
        ("minus", "M3.0 5.5 H8.0"),
        ("plus", "M3.0 5.5 H8.0 M5.5 3.0 V8.0"),
    ):
        for state in ("normal", "focused", "pressed", "disabled"):
            icon = svg("g")
            icon.append(rect(11, 11, "none"))
            icon.append(
                svg(
                    "path",
                    d=path_d,
                    fill="none",
                    stroke="#@label@",
                    stroke_opacity="@labelOpacity@",
                    stroke_width="1.35",
                    stroke_linecap="round",
                    stroke_linejoin="round",
                    opacity=".3" if state == "disabled" else "1",
                )
            )
            yield f"spin-{kind}-{state}", icon

    for suffix in ("", "-top", "-bottom"):
        for state in ("normal", "pressed"):
            sep = svg("g")
            sep.append(rect(2, 8, "none"))
            sep.append(rect(1, 8, "#@separator@", "@separatorOpacity@", x=0))
            yield f"spin-separator{suffix}-{state}", sep

    yield from bordered_box(
        "spinbox-normal",
        24,
        5,
        "#@contentBackground@",
        border="#@separator@",
        border_op="@separatorOpacity@",
        radius=5,
    )


def scrollbar():
    # macOS Sequoia overlay scroller pill (7px thumb inside 11px groove).
    for state, color, opacity in (
        ("normal", "#@secondaryLabel@", ".48"),
        ("focused", "#@label@", ".72"),
        ("pressed", "#@label@", ".92"),
    ):
        for side in ("left", "right"):
            tile = svg("g", opacity=opacity)
            tile.append(rect(6, 6, "none"))
            tx = 2 if side == "left" else 0
            tile.append(rect(4, 6, color, x=tx))
            yield f"scrollbarslider-{state}-{side}", tile

        for corner in CORNERS:
            flip_x = corner.endswith("right")
            flip_y = corner.startswith("bottom")
            tx = 6 if flip_x else 0
            ty = 6 if flip_y else 0
            tile = svg("g", opacity=opacity)
            tile.append(rect(6, 6, "none"))
            inner = svg("g", transform=f"translate({tx} {ty}) scale({-1 if flip_x else 1} {-1 if flip_y else 1})")
            inner.append(svg("path", d="M2 6 A4 4 0 0 1 6 2 V6 Z", fill=color))
            tile.append(inner)
            yield f"scrollbarslider-{state}-{corner}", tile

        for pos in ("top", "bottom") + CORNERS:
            tile = svg("g", opacity=opacity)
            tile.append(rect(6, 6, "none"))
            tile.append(rect(4, 4, color, x=1, y=1, rx=2))
            yield f"expand-scrollbarslider-{state}-{pos}", tile

    for state in ("normal", "focused", "pressed"):
        yield f"grip-{state}", rect(12, 12, "none")


def misc_widgets():
    # MDI subwindow traffic light buttons.
    mdi_colors = {
        "close": "#@error@",
        "minimize": "#@warning@",
        "maximize": "#@success@",
        "restore": "#@success@",
        "shade": "#@controlBackground@",
    }
    for name, color in mdi_colors.items():
        for state in ("normal", "disabled"):
            btn = svg("g")
            btn.append(rect(12, 12, "none"))
            btn.append(
                svg(
                    "circle",
                    cx=6,
                    cy=6,
                    r=5.2,
                    fill=color if state == "normal" else "#@tertiaryLabel@",
                    fill_opacity="1" if state == "normal" else ".4",
                )
            )
            yield f"mdi-{name}-{state}", btn

    # Splitters, toolbar handle, resize grip, dial.
    yield "splitter-normal", rect(4, 4, "#@separator@", "@separatorOpacity@")
    for state, op in (("normal", ".4"), ("focused", ".7"), ("pressed", "1")):
        g = svg("g")
        g.append(rect(32, 4, "none"))
        g.append(rect(18, 2, "#@secondaryLabel@", op, x=7, y=1, rx=1))
        yield f"splitter-grip-{state}", g

    handle = svg("g")
    handle.append(rect(10, 16, "none"))
    handle.append(rect(2, 10, "#@separator@", "@separatorOpacity@", x=4, y=3, rx=1))
    yield "toolbar-handle", handle

    for state, op in (("normal", ".45"), ("focused", ".8")):
        g = svg("g")
        g.append(rect(12, 12, "none"))
        g.append(
            svg(
                "path",
                d="M10 3 L3 10 M10 7 L7 10",
                fill="none",
                stroke="#@secondaryLabel@",
                stroke_opacity=op,
                stroke_width="1.2",
                stroke_linecap="round",
            )
        )
        yield f"resize-grip-{state}", g

    dial = svg("g")
    dial.append(svg("circle", cx=16, cy=16, r=14, fill="#@controlBackground@", stroke="#@separator@", stroke_width="1"))
    yield "dial", dial
    dh = svg("g")
    dh.append(svg("circle", cx=4, cy=4, r=3, fill="#@controlAccent@"))
    yield "dial-handle", dh
    yield "dial-notches", rect(2, 4, "#@secondaryLabel@", ".6")


def artwork():
    yield from directions()
    yield from tab_tiles()
    yield from check_indicators()
    yield from slider_and_controls()
    yield from scrollbar()
    yield from misc_widgets()

    # Push buttons (Sequoia r=5, subtle top bevel, accent primary/default state).
    yield from bordered_box(
        "button-normal", 32, 12, "#@controlBackground@", radius=5, inset=2, top_highlight=0.14
    )
    yield from bordered_box(
        "button-focused", 32, 12, "#@hoveredControlBackground@", radius=5, inset=2, top_highlight=0.16
    )
    yield from bordered_box(
        "button-pressed", 32, 12, "#@pressedControlBackground@", radius=5, inset=2
    )
    yield from bordered_box(
        "button-toggled",
        32,
        12,
        "#@accentFill@",
        border="#@controlAccent@",
        border_op=1,
        radius=5,
        inset=2,
        top_highlight=0.22,
    )
    yield from bordered_box(
        "button-toggled-inactive", 32, 12, "#@pressedControlBackground@", radius=5, inset=2
    )
    yield from bordered_box(
        "button-default",
        32,
        12,
        "#@accentFill@",
        border="#@controlAccent@",
        border_op=1,
        radius=5,
        inset=2,
        top_highlight=0.24,
    )
    yield from bordered_box(
        "button-default-inactive", 32, 12, "#@inactiveSelectionBackground@", radius=5, inset=2
    )
    yield "button-separator-normal", rect(1, 16, "#@separator@", "@separatorOpacity@")
    yield "button-default-indicator", rect(4, 4, "none")

    # Toolbar buttons (transparent at rest, subtle Sequoia hover/press pill).
    yield from bordered_box("tbutton-normal", 24, 10, "none", border=None, border_w=0, radius=5)
    yield from bordered_box("tbutton-normal-inactive", 24, 10, "none", border=None, border_w=0, radius=5)
    yield from bordered_box(
        "tbutton-focused",
        24,
        10,
        "#@hoverOverlay@",
        "@hoverOverlayOpacity@",
        border=None,
        border_w=0,
        radius=5,
        inset=2,
    )
    yield from bordered_box(
        "tbutton-pressed",
        24,
        10,
        "#@pressedOverlay@",
        "@pressedOverlayOpacity@",
        border=None,
        border_w=0,
        radius=5,
        inset=2,
    )
    yield from bordered_box(
        "tbutton-toggled",
        24,
        10,
        "#@pressedOverlay@",
        "@pressedOverlayOpacity@",
        border="#@separator@",
        border_op="@separatorOpacity@",
        radius=5,
        inset=2,
    )
    yield from bordered_box(
        "tbutton-toggled-inactive",
        24,
        10,
        "#@hoverOverlay@",
        "@hoverOverlayOpacity@",
        border=None,
        border_w=0,
        radius=5,
        inset=2,
    )
    yield "tbutton-separator", rect(1, 16, "#@separator@", "@separatorOpacity@")
    yield "tbutton-separator-top", rect(1, 4, "none")
    yield "tbutton-separator-bottom", rect(1, 4, "none")

    # Text fields & toolbar search fields (macOS recessed border + translucent accent focus ring).
    for prefix in ("lineedit", "tlineedit"):
        yield from bordered_box(
            f"{prefix}-normal",
            32,
            10,
            "#@contentBackground@",
            border="#@separator@",
            border_op="@separatorOpacity@",
            radius=5,
            inset=2,
        )
        yield from bordered_box(
            f"{prefix}-focused",
            32,
            10,
            "#@contentBackground@",
            border="#@controlAccent@",
            border_op=1,
            radius=5,
            inset=2,
            halo="#@controlAccent@",
            halo_op=0.45,
        )

    # Generic keyboard focus ring.
    yield from bordered_box(
        "focus",
        16,
        5,
        "none",
        border="#@controlAccent@",
        border_op=0.75,
        border_w=2,
        radius=5,
        include_center=False,
    )

    # Menus, menu items, menu bar items, tooltips.
    yield from bordered_box(
        "menu-normal",
        48,
        9,
        "#@menuBackground@",
        border="#@separator@",
        border_op="@separatorOpacity@",
        radius=8,
    )
    yield from shadow_tiles("menu-shadow", 4)
    yield from frame_tiles("menuitem-normal", 8, 8, "#@activeSelectionBackground@", tension=(0, 1))
    sep = svg("g")
    sep.append(rect(24, 5, "none"))
    sep.append(rect(24, 1, "#@separator@", "@separatorOpacity@", y=2))
    yield "menuitem-separator", sep
    yield "menuitem-tearoff-focused", rect(24, 6, "#@activeSelectionBackground@")

    for state, fill, op in (
        ("pressed", "#@activeSelectionBackground@", 1),
        ("toggled", "#@pressedOverlay@", "@pressedOverlayOpacity@"),
    ):
        yield from frame_tiles(f"menubaritem-{state}", 16, 4, fill, op)

    yield from bordered_box(
        "tooltip-normal",
        48,
        6,
        "#@popoverBackground@",
        0.92,
        border="#@separator@",
        border_op="@separatorOpacity@",
        radius=6,
    )
    yield from shadow_tiles("tooltip-shadow", 6)

    # Item views (Dolphin / lists / trees) — crisp 6px Sequoia rounded selection pill.
    for state, color, opacity in (
        ("focused", "#@hoverOverlay@", "@hoverOverlayOpacity@"),
        ("pressed", "#@activeSelectionBackground@", 1),
        ("toggled", "#@inactiveSelectionBackground@", 1),
    ):
        yield from frame_tiles(f"itemview-{state}", 8, 6, color, opacity)

    # Containers, frames, headers, statusbar.
    yield from bordered_box("common-normal", 24, 4, "none", border="#@separator@", border_op="@separatorOpacity@", radius=5)
    yield from bordered_box("group-normal", 24, 5, "#@secondaryBackground@", 0.5, border="#@separator@", border_op="@separatorOpacity@", radius=6)
    yield from bordered_box("tframe-normal", 24, 4, "#@contentBackground@", border="#@separator@", border_op="@separatorOpacity@", radius=5)
    yield "tframe-normal-pattern", rect(24, 24, "none")

    # Flat macOS Finder table column header: secondary fill, 1px bottom hairline + subtle right divider.
    for state, fill, op in (
        ("normal", "#@secondaryBackground@", 1),
        ("focused", "#@hoverOverlay@", "@hoverOverlayOpacity@"),
        ("pressed", "#@pressedOverlay@", "@pressedOverlayOpacity@"),
        ("toggled", "#@secondaryBackground@", 1),
    ):
        yield f"header-{state}", rect(24, 24, fill, op)
        for side in SIDES + CORNERS:
            w = 24 if side in ("top", "bottom") else 4
            h = 4 if side in ("top", "bottom") or side in CORNERS else 24
            tile = svg("g")
            tile.append(rect(w, h, fill, op))
            if side in ("bottom", "bottomleft", "bottomright"):
                tile.append(rect(w, 1, "#@separator@", "@separatorOpacity@", y=h - 1))
            if side == "right":
                tile.append(rect(1, 16, "#@separator@", "@separatorOpacity@", x=w - 1, y=4))
            yield f"header-{state}-{side}", tile
    yield "header-separator", rect(1, 16, "#@separator@", "@separatorOpacity@")

    # Flat macOS Finder statusbar: toolbar fill with only a crisp 1px top hairline separator.
    yield "statusbar-normal", rect(24, 24, "#@toolbarBackground@", 1)
    for side in SIDES + CORNERS:
        w = 24 if side in ("top", "bottom") else 4
        h = 4 if side in ("top", "bottom") or side in CORNERS else 24
        tile = svg("g")
        tile.append(rect(w, h, "#@toolbarBackground@", 1))
        if side in ("top", "topleft", "topright"):
            tile.append(rect(w, 1, "#@separator@", "@separatorOpacity@", y=0))
        yield f"statusbar-normal-{side}", tile

    # Progress bar track & active/inactive/disabled fills.
    yield from frame_tiles("progress-normal", 32, 6, "#000000", ".32")
    yield from frame_tiles("progress-pattern-normal", 32.5, 7.5, "#@accentFill@", tension=(8 / 15, 8 / 15))
    yield from frame_tiles("progress-pattern-normal-inactive", 32.5, 7.5, "#@inactiveSelectionBackground@", tension=(8 / 15, 8 / 15))
    yield from frame_tiles("progress-pattern-disabled", 32.5, 7.5, "#@tertiaryLabel@", ".5", tension=(8 / 15, 8 / 15))

    # Docks & toolbars.
    for state in ("normal", "focused"):
        for ident, tile in frame_tiles(f"dock-{state}", 30, 5, "#@separator@", "@separatorOpacity@", tension=None):
            yield ident, rect(30, 30, "#@sidebarBackground@") if ident == f"dock-{state}" else tile

    for state, background in (("normal", "toolbarBackground"), ("normal-inactive", "secondaryBackground")):
        color, opacity = f"#@{background}@", f"@{background}Opacity@"
        yield f"toolbar-{state}", rect(32, 24, color, opacity)
        for side in ("left", "right"):
            yield f"toolbar-{state}-{side}", rect(4, 24, color, opacity)
        for side in ("top", "topleft", "topright"):
            yield f"toolbar-{state}-{side}", rect(32 if side == "top" else 4, 4, color, opacity)
        for side in ("bottom", "bottomleft", "bottomright"):
            w = 32 if side == "bottom" else 4
            tile = svg("g")
            tile.append(rect(w, 4, color, opacity))
            tile.append(rect(w, 1, "#@separator@", "@separatorOpacity@", y=3))
            yield f"toolbar-{state}-{side}", tile

    # Windows, dialogs, titlebars, window mask.
    yield "window-normal", rect(30, 30, "#@windowBackground@")
    yield "window-normal-inactive", rect(30, 30, "#@windowBackground@")
    yield "dialog-normal", rect(30, 30, "#@windowBackground@")
    yield "dialog-normal-inactive", rect(30, 30, "#@windowBackground@")
    yield "titlebar-normal", rect(24, 24, "#@toolbarBackground@")
    yield "titlebar-focused", rect(24, 24, "#@toolbarBackground@")
    yield from frame_tiles("mask", 16, 8, "#000000", 1)
    yield "mask-center", rect(16, 16, "#000000", 1)

    # Kvantum frame-expansion marker hints.
    for ident in (
        "expand-button-normal",
        "expand-button-default",
        "expand-itemview-normal",
        "expand-lineedit-normal",
        "expand-tlineedit-normal",
        "expand-progress-normal",
        "expand-progress-pattern-normal",
        "expand-tab-normal",
        "expand-tbutton-normal",
    ):
        yield ident, rect(10, 10, "#000000", 0)


def authored():
    root = svg("svg", width=2400, height=3200, version="1.1")
    for slot, (ident, tile) in enumerate(artwork()):
        frame = svg("g", id=ident, transform=f"translate({slot % 24 * 64}, {slot // 24 * 64})")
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
            missing = set(refs) - ids
            if missing:
                raise ValueError(f"missing SVG references: {', '.join(sorted(missing))}")
    return ids


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("target", type=argparse.FileType("wb"))
    parser.add_argument("--palette", type=argparse.FileType("r"))
    args = parser.parse_args()

    root = authored()
    validate_ids(root)
    palette = json.load(args.palette) if args.palette else None
    if palette is not None:
        apply_palette(root, palette)

    ET.ElementTree(root).write(args.target, encoding="utf-8", xml_declaration=True)


if __name__ == "__main__":
    main()

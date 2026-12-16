"""Popup materials, masks, and shadows for Plasma's frame protocol."""

from svg import Layer, Paint, TILES, corner, document, edge_hints, element, frame, hint, rect


RADIUS = 12
CENTER = (20, 20)
SHADOW = 12
CURVE = .62
CORNERS = ("topleft", "topright", "bottomleft", "bottomright")
STRAIGHTS = ("top", "right", "bottom", "left", "center")


def shadow(root, fade, rim):
    defs = element(root, "defs")
    extent = RADIUS + SHADOW
    for y, tiles in enumerate(TILES):
        for x, tile in enumerate(tiles):
            w, h = CENTER[0] if x == 1 else extent, CENTER[1] if y == 1 else extent
            tx = (0, extent, extent + CENTER[0])[x]
            ty = 52 + (0, extent, extent + CENTER[1])[y]
            group = element(root, "g", id=f"shadow-{tile}", transform=f"translate({tx} {ty})")
            rect(group, 0, 0, w, h, fill="none")
            if tile == "center":
                continue
            gradient_id = f"fade-{tile}"
            paint = Paint(f"url(#{gradient_id})")
            if x != 1 and y != 1:
                gradient = element(defs, "radialGradient", id=gradient_id, gradientUnits="userSpaceOnUse",
                                   cx=extent if x == 0 else 0, cy=extent if y == 0 else 0, r=extent)
                stops = ((0, fade), (.50, fade), (.92, 0), (1, 0))
                inside = corner(extent, SHADOW, CURVE, x == 2, y == 2)
                outside = corner(extent, SHADOW - 1, CURVE, x == 2, y == 2)
                outline = f"M0 0 H{w} V{h} H0 Z {inside}"
                element(group, "path", d=outline, fill_rule="evenodd", **paint.attrs())
                element(group, "path", d=f"{outside} {inside}", fill_rule="evenodd", **rim.attrs())
            else:
                horizontal = y != 1
                dx = 0 if horizontal else (-SHADOW if x == 2 else SHADOW)
                dy = 0 if not horizontal else (-SHADOW if y == 2 else SHADOW)
                from_x, from_y = w if dx < 0 else 0, h if dy < 0 else 0
                gradient = element(defs, "linearGradient", id=gradient_id, gradientUnits="userSpaceOnUse",
                                   x1=from_x, y1=from_y, x2=from_x+dx, y2=from_y+dy)
                stops = ((0, 0), (.16, 0), (1, fade))
                rect(group, w-SHADOW if dx < 0 else 0, h-SHADOW if dy < 0 else 0,
                     w if horizontal else SHADOW, SHADOW if horizontal else h, **paint.attrs())
                rect(group, SHADOW if dx < 0 else SHADOW-1 if dx else 0,
                     SHADOW if dy < 0 else SHADOW-1 if dy else 0,
                     w if horizontal else 1, 1 if horizontal else h, **rim.attrs())
            for position, opacity in stops:
                element(gradient, "stop", offset=position, stop_color="#000", stop_opacity=opacity)


def balloon(root):
    # The shadow follows the two sloping edges and fades above the tip.
    defs = element(root, "defs")
    for name, tag, coords in (
        ("tip", "radialGradient", {"cx": 29, "cy": 11, "r": 11}),
        ("edge", "linearGradient", {"x1": 29, "y1": 11, "x2": 21.22, "y2": 3.22}),
    ):
        gradient = element(defs, tag, id="balloon-fade-" + name, gradientUnits="userSpaceOnUse", **coords)
        for offset, opacity in ((0, .45), (.18, .29), (.36, .16), (.55, .075), (.73, .027), (1, 0)):
            element(gradient, "stop", offset=offset, stop_color="#000", stop_opacity=opacity)
    transforms = {
        "top": "translate(0 132)",
        "right": "translate(86 132) rotate(90)",
        "bottom": "translate(150 155) rotate(180)",
        "left": "translate(174 190) rotate(270)",
    }
    for side, transform in transforms.items():
        group = element(root, "g", id=f"balloon-tip-{side}", transform=transform)
        rect(group, 0, 0, 58, 23, fill="none")
        element(group, "path", d="M18 0 H40 L29 11 Z", fill="url(#balloon-fade-tip)")
        for reflected in (False, True):
            reflection = {"transform": "translate(58 0) scale(-1 1)"} if reflected else {}
            element(group, "path", d="M18 0 L29 11 L18 22 H0 V18 Z", fill="url(#balloon-fade-edge)",
                    **reflection)
        element(group, "path", d="M18 23 H40 L29 12.5 Z", style="color:#eff0f1",
                **Paint("ColorScheme-Background", .8).attrs())
        element(group, "path", d="M16.5 23 L28.3 11.2 Q29 10.5 29.7 11.2 L41.5 23 H39.5 L29 13 L18.5 23 Z",
                **Paint("#fff", .97).attrs())


def surface(kind, solid):
    is_dialog = kind == "dialog"
    root = document(200, 195, {"Background": "#363636", "SeparatorBackground": "#363636"})
    if solid:
        fill = Paint("ColorScheme-Background") if is_dialog else Paint("#333333")
        rim = Paint("#fff", .15 if is_dialog else .10)
    else:
        fill = Paint("#1a1a1a", 165 / 255)
        rim = Paint("#fff", .145 if is_dialog else .10)
    frame(root, "", RADIUS, CENTER, [Layer(fill), Layer(rim, rim=1)], curve=CURVE)
    mask = Paint("#000")
    mask_inset = 0 if solid and not is_dialog else 1
    frame(root, "mask", RADIUS, CENTER, [Layer(mask, inset=mask_inset, tiles=CORNERS), Layer(mask, tiles=STRAIGHTS)],
          column=64)
    edge_hints(root, "", "margin", 8, 4)
    edge_hints(root, "", "inset", .2, 4)
    edge_hints(root, "shadow-", "inset", SHADOW, 4)
    edge_hints(root, "shadow-", "margin", SHADOW, 4)
    hint(root, "hint-tile-center", 5, 5)
    rim = Paint("ColorScheme-SeparatorBackground" if solid and is_dialog else "#000", .67 if solid else .82)
    shadow(root, .10 if is_dialog else .06, rim)
    if solid and is_dialog:
        balloon(root)
    return root

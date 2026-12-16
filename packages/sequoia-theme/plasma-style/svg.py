"""Shared nine-slice geometry and KDE color roles."""

from dataclasses import dataclass
from xml.etree.ElementTree import Element, SubElement


TILES = (
    ("topleft", "top", "topright"),
    ("left", "center", "right"),
    ("bottomleft", "bottom", "bottomright"),
)
SIDES = ("top", "right", "bottom", "left")


def element(parent, tag, **attrs):
    return SubElement(parent, tag, {key.replace("_", "-"): str(value) for key, value in attrs.items()})


@dataclass(frozen=True)
class Paint:
    color: str
    alpha: float = 1

    def attrs(self):
        attrs = {"fill": self.color}
        if self.color.startswith("ColorScheme-"):
            attrs["fill"] = "currentColor"
            attrs["class"] = self.color
        if self.alpha != 1:
            attrs["fill_opacity"] = self.alpha
        return attrs


@dataclass(frozen=True)
class Layer:
    paint: Paint
    inset: float = 0
    rim: float = 0
    tiles: tuple[str, ...] = ()


def rect(parent, x, y, width, height, **attrs):
    return element(parent, "rect", x=x, y=y, width=width, height=height, **attrs)


def hint(root, name, width=2, height=2):
    # A zero-sized rect is discarded by QtSvg, so KSvg would use the tile size.
    rect(root, 0, 0, max(width, .1), max(height, .1), id=name, fill="none")


def edge_hints(root, prefix, kind, size, cross=2):
    for side in SIDES:
        if side in ("top", "bottom"):
            hint(root, f"{prefix}hint-{side}-{kind}", cross, size)
        else:
            hint(root, f"{prefix}hint-{side}-{kind}", size, cross)


def corner(radius, inset, curve, right=False, bottom=False):
    """Return a quarter curve with horizontal and vertical tangents."""
    control = inset + (radius - inset) * (1 - curve)

    def point(x, y):
        return f"{radius-x if right else x:.4f} {radius-y if bottom else y:.4f}"

    return (
        f"M{point(inset, radius)} C{point(inset, control)} {point(control, inset)} {point(radius, inset)}"
        f" L{point(radius, radius)} Z"
    )


def frame(root, name, radius, center, layers, *, row=0, column=0, curve=0.5523):
    prefix = f"{name}-" if name else ""
    for y, tiles in enumerate(TILES):
        for x, tile in enumerate(tiles):
            w, h = center[0] if x == 1 else radius, center[1] if y == 1 else radius
            xpos = column + (0, radius, radius + center[0])[x]
            ypos = row + (0, radius, radius + center[1])[y]
            group = element(root, "g", id=prefix + tile, transform=f"translate({xpos} {ypos})")
            # Empty tiles and transparent margins still participate in KSvg sizing.
            rect(group, 0, 0, w, h, fill="none")
            for layer in layers:
                if layer.tiles and tile not in layer.tiles:
                    continue
                attrs = layer.paint.attrs()
                outer = layer.inset
                inner = outer + layer.rim if layer.rim else radius
                if x != 1 and y != 1:
                    outline = corner(radius, outer, curve, x == 2, y == 2)
                    if layer.rim and inner < radius:
                        outline += " " + corner(radius, inner, curve, x == 2, y == 2)
                    element(group, "path", d=outline, fill_rule="evenodd", **attrs)
                elif x == 1 and y != 1:
                    rect(group, 0, outer if y == 0 else radius - inner, w, inner - outer, **attrs)
                elif y == 1 and x != 1:
                    rect(group, outer if x == 0 else radius - inner, 0, inner - outer, h, **attrs)
                elif not layer.rim:
                    rect(group, 0, 0, w, h, **attrs)


def document(width, height, colors=None):
    root = Element("svg", xmlns="http://www.w3.org/2000/svg",
                   viewBox=f"0 0 {width} {height}", width=str(width), height=str(height))
    if colors:
        css = element(root, "style", id="current-color-scheme", type="text/css")
        css.text = "\n" + "\n".join(
            f".ColorScheme-{role} {{ color: {color}; stop-color: {color}; }}" for role, color in colors.items()
        ) + "\n"
    return root

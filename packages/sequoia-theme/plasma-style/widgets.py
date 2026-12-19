"""Plasma widget states built from shared rounded frames."""

from math import cos, radians, sin, sqrt

from svg import Layer, Paint, document, edge_hints, element, frame, hint, rect


WHITE = "#fff"
BLACK = "#000"
BLUE = "#007AFF"
TOP = ("topleft", "top", "topright")


def button():
    root = document(150, 370)
    size = (48, 24)
    for index, (state, color, edge) in enumerate((
        ("normal", "#4d4d4d", .14), ("hover", "#636363", .10), ("pressed", "#0066D6", .18),
    )):
        layers = [Layer(Paint(BLACK, .28)), Layer(Paint(color), inset=1)]
        if edge:
            layers.append(Layer(Paint(WHITE, edge), inset=1, rim=1, tiles=TOP))
        frame(root, state, 5, size, layers, row=index*46)
        edge_hints(root, f"{state}-", "margin", 0 if state == "hover" else 6)
    frame(root, "focus", 5, size, [Layer(Paint(BLUE, .65), rim=2)], row=138)
    frame(root, "mask-normal", 5, size, [Layer(Paint(BLACK))], row=184)
    edge_hints(root, "focus-", "margin", 0)
    for index, (state, opacity, margin) in enumerate((("focus", .20, 0), ("hover", .20, 4), ("pressed", .30, 4))):
        prefix = f"toolbutton-{state}"
        frame(root, prefix, 5, (22, 22), [Layer(Paint(WHITE, opacity))], row=230+index*40)
        edge_hints(root, prefix + "-", "margin", margin)
    return root


def lineedit():
    root = document(75, 165)
    size = (48, 36)
    hint(root, "hint-tile-center")
    hint(root, "hint-focus-over-base")
    frame(root, "base", 5, size, [Layer(Paint(WHITE, .06), inset=1)])
    edge_hints(root, "base-", "margin", 6)
    for index, (state, opacity, ring, ring_alpha) in enumerate((
        ("hover", .01, BLUE, .45), ("focus", .02, BLUE, .75),
    )):
        layers = [Layer(Paint(WHITE, opacity), inset=3), Layer(Paint(ring, ring_alpha), inset=1, rim=2)]
        frame(root, state, 5, size, layers, row=54*(index+1))
        edge_hints(root, state + "-", "margin", 0)
    return root


def viewitem():
    root = document(68, 250)
    hint(root, "hint-tile-center", 40, 40)
    for index, (state, opacity) in enumerate((
        ("normal", 0), ("hover", .15), ("selected", .15), ("selected+hover", .20),
    )):
        frame(root, state, 5, (48, 48), [Layer(Paint(WHITE, opacity))], row=62*index)
    return root


def scrollbar():
    root = document(45, 56, {"ButtonText": "#232629"})
    hint(root, "hint-tile-center")
    hint(root, "hint-scrollbar-size", 7, 7)
    hint(root, "private-hint-show-separator")
    for index, (state, opacity) in enumerate((
        ("background-horizontal", .12), ("background-vertical", .12),
        ("slider", .45), ("mouseover-slider", .65),
    )):
        frame(root, state, 3.5, (3, 3), [Layer(Paint("ColorScheme-ButtonText", opacity))], row=12*index)
        edge_hints(root, state + "-", "inset", 6, 3)
    return root


def bar_meter():
    root = document(24, 24, {"Highlight": "#3daee9"})
    hint(root, "hint-tile-center", 4, 4)
    hint(root, "hint-bar-size", 6, 6)
    frame(root, "bar-inactive", 3, (2, 2), [Layer(Paint(BLACK, .10))])
    frame(root, "bar-active", 3, (2, 2), [Layer(Paint("ColorScheme-Highlight"))], row=12)
    return root


def spinner(root, ident, size, radius, inner_radius, taper, offset=0, x=0):
    group = element(root, "g", id=ident, transform=f"translate({x} 0)")
    rect(group, 0, 0, size, size, fill="none")
    center = size / 2
    count = 72
    span = 280

    def point(index, outside):
        angle = radians(-90 - span * index / count)
        direction = cos(angle)
        distance = inner_radius
        if outside:
            # A nearly concentric ring narrows smoothly to a point.
            edge = offset * direction + sqrt(radius**2 - (offset * sin(angle))**2)
            distance += (edge - inner_radius) * (1 - (index / count)**taper)
        return f"{center + size * distance * direction:.4f} {center + size * distance * sin(angle):.4f}"

    outer = [point(i, True) for i in range(count+1)]
    inner = [point(i, False) for i in range(count-1, -1, -1)]
    tip = f"{center + size * .047:.4f} {center - size * (radius + inner_radius) / 2:.4f}"
    paint = Paint("ColorScheme-ButtonFocus")
    element(group, "path", d="M" + " L".join(outer + inner) + f" Q{tip} {outer[0]} Z", **paint.attrs())


def busywidget():
    root = document(136, 136, {"ButtonFocus": "#3daee9"})
    spinner(root, "busywidget", 136, .450, .405, 5.3)
    spinner(root, "22-22-busywidget", 22, .459, .364, 5, .004, x=150)
    spinner(root, "16-16-busywidget", 16, .443, .350, 5, .005, x=180)
    hint(root, "hint-rotation-angle", 14, 14)
    group = element(root, "g", id="stopped", transform="translate(150 35)")
    rect(group, 0, 0, 136, 136, fill="none")
    for x, radius in ((17, 5), (68, 8), (119, 4)):
        element(group, "circle", cx=x, cy=68, r=radius, **Paint("#da4453", .90).attrs())
    return root

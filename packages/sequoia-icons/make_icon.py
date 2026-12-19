#!/usr/bin/env python3
"""Procedural macOS Sequoia / Tahoe app icon generator (Apple HIG squircle)."""

from __future__ import annotations

import argparse
import colorsys
import math
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Sequence

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont


CANVAS = 1024
# Match WhiteSur / MacTahoe icon grid exactly: 56x56 tile on 64x64 canvas (87.5%), rx=13 (23.2%).
TILE = 896
TILE_OFFSET = (CANVAS - TILE) // 2  # 64px margin on each side
CORNER_RADIUS = 208.0  # 13/64 * 1024 (matches WhiteSur/MacTahoe rx=13 on 56x56)
CORNER_SMOOTHING = 0.5


def squircle_path(x: float, y: float, w: float, h: float, r: float, s: float = CORNER_SMOOTHING) -> str:
    """Exact Apple/Figma continuous-curvature squircle SVG path."""
    max_r = min(w, h) / 2.0
    r = min(r, max_r)
    p = min(max_r, (1.0 + s) * r)
    alpha = math.radians(45.0 * s)
    beta = math.radians(90.0 * (1.0 - s))
    tan_half = math.tan(alpha / 2.0)
    c = r * tan_half * math.cos(alpha)
    d = r * tan_half * math.sin(alpha)
    arc = math.sin(beta / 2.0) * r * math.sqrt(2.0)
    b = max(0.0, (p - arc - c - d) / 3.0)
    a = 2.0 * b
    k = p - a - b - c  # distance from corner along edge to arc endpoint

    x0, y0, x1, y1 = x, y, x + w, y + h
    return (
        f"M {x0 + p:.3f},{y0:.3f} "
        f"L {x1 - p:.3f},{y0:.3f} "
        f"C {x1 - (p - a):.3f},{y0:.3f} {x1 - (p - a - b):.3f},{y0:.3f} {x1 - k:.3f},{y0 + d:.3f} "
        f"A {r:.3f},{r:.3f} 0 0 1 {x1 - d:.3f},{y0 + k:.3f} "
        f"C {x1:.3f},{y0 + (p - a - b):.3f} {x1:.3f},{y0 + (p - a):.3f} {x1:.3f},{y0 + p:.3f} "
        f"L {x1:.3f},{y1 - p:.3f} "
        f"C {x1:.3f},{y1 - (p - a):.3f} {x1:.3f},{y1 - (p - a - b):.3f} {x1 - d:.3f},{y1 - k:.3f} "
        f"A {r:.3f},{r:.3f} 0 0 1 {x1 - k:.3f},{y1 - d:.3f} "
        f"C {x1 - (p - a - b):.3f},{y1:.3f} {x1 - (p - a):.3f},{y1:.3f} {x1 - p:.3f},{y1:.3f} "
        f"L {x0 + p:.3f},{y1:.3f} "
        f"C {x0 + (p - a):.3f},{y1:.3f} {x0 + (p - a - b):.3f},{y1:.3f} {x0 + k:.3f},{y1 - d:.3f} "
        f"A {r:.3f},{r:.3f} 0 0 1 {x0 + d:.3f},{y1 - k:.3f} "
        f"C {x0:.3f},{y1 - (p - a - b):.3f} {x0:.3f},{y1 - (p - a):.3f} {x0:.3f},{y1 - p:.3f} "
        f"L {x0:.3f},{y0 + p:.3f} "
        f"C {x0:.3f},{y0 + (p - a):.3f} {x0:.3f},{y0 + (p - a - b):.3f} {x0 + d:.3f},{y0 + k:.3f} "
        f"A {r:.3f},{r:.3f} 0 0 1 {x0 + k:.3f},{y0 + d:.3f} "
        f"C {x0 + (p - a - b):.3f},{y0:.3f} {x0 + (p - a):.3f},{y0:.3f} {x0 + p:.3f},{y0:.3f} Z"
    )


def parse_hex(color: str) -> tuple[int, int, int]:
    s = color.strip().lstrip("#")
    if len(s) == 3:
        s = "".join(ch * 2 for ch in s)
    if len(s) != 6:
        raise ValueError(f"Expected #RRGGBB color, got {color!r}")
    return int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)


def to_hex(rgb: tuple[int, int, int]) -> str:
    r, g, b = (max(0, min(255, int(round(c)))) for c in rgb)
    return f"#{r:02x}{g:02x}{b:02x}"


def adjust_lightness(rgb: tuple[int, int, int], delta_l: float, scale_s: float = 1.0) -> tuple[int, int, int]:
    h, l, s = colorsys.rgb_to_hls(rgb[0] / 255.0, rgb[1] / 255.0, rgb[2] / 255.0)
    l = max(0.0, min(1.0, l + delta_l))
    s = max(0.0, min(1.0, s * scale_s))
    r, g, b = colorsys.hls_to_rgb(h, l, s)
    return int(round(r * 255)), int(round(g * 255)), int(round(b * 255))


def render_svg_to_image(svg_text: str, width: int = CANVAS, height: int = CANVAS) -> Image.Image:
    resvg = shutil.which("resvg")
    if not resvg:
        raise RuntimeError("resvg binary not found in PATH")
    with tempfile.TemporaryDirectory() as td:
        src = Path(td) / "in.svg"
        dst = Path(td) / "out.png"
        src.write_text(svg_text, encoding="utf-8")
        subprocess.run(
            [resvg, "--width", str(width), "--height", str(height), str(src), str(dst)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
        )
        with Image.open(dst) as im:
            return im.convert("RGBA")


def detect_image_kind(path: Path) -> str:
    """Detect 'svg', 'icns', or 'raster' using magic bytes first, then file extension."""
    try:
        head = path.read_bytes()[:256]
    except OSError:
        head = b""
    if head.startswith(b"icns"):
        return "icns"
    stripped = head.lstrip()
    if stripped.startswith(b"<svg") or (stripped.startswith(b"<?xml") and b"<svg" in head.lower()):
        return "svg"
    suffix = path.suffix.lower()
    if suffix in (".svg", ".svgz"):
        return "svg"
    if suffix == ".icns":
        return "icns"
    return "raster"


def load_source_image(path: Path, target_size: int = CANVAS) -> Image.Image:
    """Load SVG, ICNS, PNG, JPEG, or WebP as an RGBA PIL Image."""
    kind = detect_image_kind(path)
    if kind == "svg":
        resvg = shutil.which("resvg")
        if not resvg:
            raise RuntimeError("resvg binary not found in PATH")
        with tempfile.TemporaryDirectory() as td:
            dst = Path(td) / "rendered.png"
            subprocess.run(
                [resvg, "--width", str(target_size), "--height", str(target_size), str(path), str(dst)],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.PIPE,
            )
            with Image.open(dst) as im:
                return im.convert("RGBA")

    if kind == "icns":
        # Prefer icns2png when available (handles ic10/ic09/ic08 cleanly), fallback to Pillow.
        icns2png = shutil.which("icns2png")
        if icns2png:
            with tempfile.TemporaryDirectory() as td:
                res = subprocess.run(
                    [icns2png, "-x", "-o", td, str(path)],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.PIPE,
                )
                if res.returncode == 0:
                    pngs = list(Path(td).glob("*.png"))
                    if pngs:
                        best = None
                        best_area = -1
                        for p in pngs:
                            with Image.open(p) as im:
                                area = im.width * im.height
                                if area > best_area:
                                    best_area = area
                                    best = im.convert("RGBA")
                        if best is not None:
                            return best
        with Image.open(path) as im:
            sizes = im.info.get("sizes")
            if sizes:
                largest = max(sizes, key=lambda wh: wh[0] * wh[1])
                im.size = largest
            return im.convert("RGBA")

    with Image.open(path) as im:
        return im.convert("RGBA")


def trim_transparent(im: Image.Image, alpha_threshold: int = 8) -> Image.Image:
    alpha = im.getchannel("A")
    mask = alpha.point(lambda a: 255 if a > alpha_threshold else 0)
    bbox = mask.getbbox()
    if not bbox:
        return im
    return im.crop(bbox)


def is_full_bleed(im: Image.Image) -> bool:
    """Detect whether an image is already a full-bleed square or squircle tile (ignoring outer drop shadows)."""
    trimmed = trim_transparent(im, alpha_threshold=128)
    w, h = trimmed.size
    if w < 16 or h < 16:
        return False
    ratio = min(w, h) / max(w, h)
    if ratio < 0.88:
        return False
    probe = trimmed.resize((64, 64), Image.Resampling.BILINEAR)
    alpha = probe.getchannel("A")
    px = alpha.load()
    fill = sum(1 for y in range(64) for x in range(64) if px[x, y] > 180) / (64.0 * 64.0)
    if fill < 0.84:
        return False
    # Check edges (away from rounded corners): chip/irregular shapes with side notches fall back to badge.
    edge_samples = (
        [px[x, 2] > 180 for x in range(14, 50)]
        + [px[x, 61] > 180 for x in range(14, 50)]
        + [px[2, y] > 180 for y in range(14, 50)]
        + [px[61, y] > 180 for y in range(14, 50)]
    )
    if (sum(edge_samples) / len(edge_samples)) < 0.94:
        return False
    # Points at (8,8) are inside a squircle (r<=25%) but outside a circle (dist 33.2 > 32)
    diag = sum(1 for x, y in ((8, 8), (55, 8), (8, 55), (55, 55)) if px[x, y] > 180)
    return diag >= 3


def is_disc_badge(im: Image.Image) -> bool:
    """Detect a solid circular/disc badge (opaque disc whose corners lie outside the circle)."""
    trimmed = trim_transparent(im, alpha_threshold=32)
    w, h = trimmed.size
    if w < 16 or h < 16:
        return False
    if min(w, h) / max(w, h) < 0.90:
        return False
    probe = trimmed.resize((64, 64), Image.Resampling.BILINEAR)
    px = probe.getchannel("A").load()
    fill = sum(1 for y in range(64) for x in range(64) if px[x, y] > 180) / (64.0 * 64.0)
    # An inscribed circle fills ~pi/4 (0.785) of its bounding square; notched squares fill >0.85.
    if not (0.70 <= fill <= 0.84):
        return False
    cx = cy = 31.5
    r_in2 = (64 * 0.40) ** 2
    r_out2 = (64 * 0.46) ** 2
    disc = disc_op = ring = ring_op = 0
    for y in range(64):
        for x in range(64):
            d2 = (x - cx) ** 2 + (y - cy) ** 2
            if d2 <= r_out2:
                disc += 1
                op = px[x, y] > 180
                disc_op += int(op)
                if d2 >= r_in2:
                    ring += 1
                    ring_op += int(op)
    return (disc_op / max(1, disc)) >= 0.95 and (ring_op / max(1, ring)) >= 0.85


def bleed_backdrop(im: Image.Image) -> Image.Image:
    """Polar edge-clamp: extend a circular badge's own rim colour out to the squircle edge."""
    sw, sh = im.size
    cover = max(TILE / sw, TILE / sh)
    nw, nh = max(TILE, int(round(sw * cover))), max(TILE, int(round(sh * cover)))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left, top = (nw - TILE) // 2, (nh - TILE) // 2
    src = resized.crop((left, top, left + TILE, top + TILE))

    # Compute polar edge profile on 256x256 for speed, then composite at full TILE resolution.
    s = 256
    small = src.resize((s, s), Image.Resampling.BILINEAR)
    px = small.load()
    c = s / 2.0
    na = 360
    edge = [0.0] * na
    for y in range(s):
        dy = y - c + 0.5
        for x in range(s):
            if px[x, y][3] > 200:
                dx = x - c + 0.5
                d = math.hypot(dx, dy)
                ang = int((math.atan2(dy, dx) + math.pi) / (2.0 * math.pi) * na) % na
                if d > edge[ang]:
                    edge[ang] = d
    k = 6
    sm = [sum(edge[(a + i) % na] for i in range(-k, k + 1)) / (2 * k + 1) for a in range(na)]

    back_small = Image.new("RGBA", (s, s), (0, 0, 0, 255))
    bp = back_small.load()
    for y in range(s):
        dy = y - c + 0.5
        for x in range(s):
            dx = x - c + 0.5
            d = math.hypot(dx, dy)
            th = math.atan2(dy, dx)
            ang = int((th + math.pi) / (2.0 * math.pi) * na) % na
            r = min(d, max(sm[ang] - 2.0, 1.0))
            sx = min(s - 1, max(0, int(c + math.cos(th) * r)))
            sy = min(s - 1, max(0, int(c + math.sin(th) * r)))
            r0, g0, b0, _ = px[sx, sy]
            bp[x, y] = (r0, g0, b0, 255)

    back = back_small.filter(ImageFilter.GaussianBlur(2)).resize((TILE, TILE), Image.Resampling.BICUBIC)
    return Image.alpha_composite(back, src)


def analyze_foreground_luminance(im: Image.Image) -> float:
    """Return weighted average relative luminance (0..1) of visible pixels."""
    probe = im.resize((48, 48), Image.Resampling.BILINEAR)
    data = probe.getdata()
    lum_sum = 0.0
    weight_sum = 0.0
    for r, g, b, a in data:
        if a < 24:
            continue
        w = a / 255.0
        lum = (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0
        lum_sum += lum * w
        weight_sum += w
    if weight_sum <= 0.0:
        return 0.5
    return lum_sum / weight_sum


def resolve_background_gradient(
    bg: str | Sequence[str],
    style: str,
    dark: bool,
    fg_luminance: float | None = None,
) -> tuple[str, str, bool]:
    """Return (top_hex, bottom_hex, is_light_surface)."""
    if isinstance(bg, (list, tuple)):
        if len(bg) == 1:
            bg = bg[0]
        elif len(bg) >= 2:
            c1 = parse_hex(bg[0])
            c2 = parse_hex(bg[1])
            avg_l = (
                (0.2126 * (c1[0] + c2[0]) + 0.7152 * (c1[1] + c2[1]) + 0.0722 * (c1[2] + c2[2]))
                / (2.0 * 255.0)
            )
            return to_hex(c1), to_hex(c2), avg_l > 0.62

    key = str(bg).strip().lower()
    if key == "auto":
        if style == "tahoe":
            # Unified non-darkened Tahoe look (matching MacOS-Like Light tiles): warm white tile
            # unless the glyph itself is nearly pure white and needs a dark glass tile for contrast.
            if fg_luminance is not None and fg_luminance > 0.80:
                key = "dark"
            else:
                key = "light"
        elif fg_luminance is not None:
            if fg_luminance < 0.28:
                key = "light"
            elif fg_luminance > 0.68:
                key = "dark"
            else:
                key = "dark" if dark else "light"
        else:
            key = "dark" if dark else "light"

    if key == "dark":
        if style == "tahoe":
            return "#2c2c2f", "#1c1c1e", False
        return "#3a3a3d", "#1e1e21", False
    if key == "light":
        if style == "tahoe":
            return "#fdfcfc", "#f1efeb", True
        return "#ffffff", "#e7e7ec", True

    # Custom solid #RRGGBB -> derive tasteful subtle macOS vertical gradient.
    base = parse_hex(key)
    top = adjust_lightness(base, +0.07, 1.04)
    bot = adjust_lightness(base, -0.09, 1.06)
    lum = (0.2126 * base[0] + 0.7152 * base[1] + 0.0722 * base[2]) / 255.0
    return to_hex(top), to_hex(bot), lum > 0.62


def apply_tint(im: Image.Image, tint_hex: str) -> Image.Image:
    r, g, b = parse_hex(tint_hex)
    alpha = im.getchannel("A")
    tinted = Image.new("RGBA", im.size, (r, g, b, 255))
    tinted.putalpha(alpha)
    return tinted


def make_squircle_mask() -> Image.Image:
    path = squircle_path(TILE_OFFSET, TILE_OFFSET, TILE, TILE, CORNER_RADIUS)
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" '
        f'viewBox="0 0 {CANVAS} {CANVAS}">'
        f'<path d="{path}" fill="#ffffff"/>'
        f"</svg>"
    )
    return render_svg_to_image(svg, CANVAS, CANVAS).getchannel("A")


def render_tile_base(top_hex: str, bot_hex: str, style: str, is_light: bool) -> Image.Image:
    path = squircle_path(TILE_OFFSET, TILE_OFFSET, TILE, TILE, CORNER_RADIUS)
    if style == "tahoe":
        # Match Scrimas/MacOS-Like unified shadow (alpha=70/255, blur=10@512 -> 20@1024, drop=8@512 -> 16@1024)
        # and subtle top sheen on dark/coloured tiles.
        sheen_op = "0.0" if is_light else "0.10"
        svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{top_hex}"/>
      <stop offset="100%" stop-color="{bot_hex}"/>
    </linearGradient>
    <linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="{sheen_op}"/>
      <stop offset="55%" stop-color="#ffffff" stop-opacity="0.0"/>
    </linearGradient>
    <filter id="drop" x="-15%" y="-15%" width="130%" height="135%">
      <feDropShadow dx="0" dy="16" stdDeviation="18" flood-color="#000000" flood-opacity="0.27"/>
    </filter>
    <clipPath id="tileClip"><path d="{path}"/></clipPath>
  </defs>
  <path d="{path}" fill="url(#bg)" filter="url(#drop)"/>
  <g clip-path="url(#tileClip)">
    <rect x="{TILE_OFFSET}" y="{TILE_OFFSET}" width="{TILE}" height="{TILE}" fill="url(#sheen)"/>
  </g>
</svg>'''
    else:
        shadow_alpha = 0.24 if is_light else 0.30
        svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="{top_hex}"/>
      <stop offset="100%" stop-color="{bot_hex}"/>
    </linearGradient>
    <filter id="drop" x="-15%" y="-15%" width="130%" height="135%">
      <feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#000000" flood-opacity="{shadow_alpha:.2f}"/>
    </filter>
  </defs>
  <path d="{path}" fill="url(#bg)" filter="url(#drop)"/>
</svg>'''
    return render_svg_to_image(svg, CANVAS, CANVAS)


def render_tile_shadow_only(style: str) -> Image.Image:
    path = squircle_path(TILE_OFFSET, TILE_OFFSET, TILE, TILE, CORNER_RADIUS)
    if style == "tahoe":
        dy, blur, alpha = 16, 18, 0.27
    else:
        dy, blur, alpha = 12, 14, 0.28
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <filter id="drop" x="-15%" y="-15%" width="130%" height="135%">
      <feDropShadow dx="0" dy="{dy}" stdDeviation="{blur}" flood-color="#000000" flood-opacity="{alpha:.2f}"/>
    </filter>
  </defs>
  <path d="{path}" fill="#000000" filter="url(#drop)"/>
</svg>'''
    return render_svg_to_image(svg, CANVAS, CANVAS)


def render_tile_rim_overlay(style: str, is_light: bool) -> Image.Image:
    """Render top specular edge / Tahoe corner glass rim clipped inside the squircle."""
    path = squircle_path(TILE_OFFSET, TILE_OFFSET, TILE, TILE, CORNER_RADIUS)
    if style == "tahoe":
        # Match Scrimas/MacOS-Like Finder corner glass rim:
        # RIM_TL = (9.82, 10.719) -> (40.0, 42.755), RIM_BR = (57.0, 56.0) -> (48.0, 46.0) on 64-grid (*16 = 1024).
        # Light neutral tiles get a subtle dark hairline outline (22/255); coloured/dark tiles get the corner glass rim.
        if is_light:
            svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <clipPath id="tileClip"><path d="{path}"/></clipPath>
  </defs>
  <g clip-path="url(#tileClip)">
    <path d="{path}" fill="none" stroke="#000000" stroke-opacity="0.09" stroke-width="6"/>
  </g>
</svg>'''
        else:
            svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <clipPath id="tileClip"><path d="{path}"/></clipPath>
    <linearGradient id="rimTL" gradientUnits="userSpaceOnUse" x1="157.1" y1="171.5" x2="640.0" y2="684.1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#ffffff" stop-opacity="0.0"/>
    </linearGradient>
    <linearGradient id="rimBR" gradientUnits="userSpaceOnUse" x1="912.0" y1="896.0" x2="768.0" y2="736.0">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#ffffff" stop-opacity="0.0"/>
    </linearGradient>
    <linearGradient id="brandSheen" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.14"/>
      <stop offset="42%" stop-color="#ffffff" stop-opacity="0.0"/>
    </linearGradient>
    <filter id="rimBlur" x="-5%" y="-5%" width="110%" height="110%">
      <feGaussianBlur stdDeviation="3.5"/>
    </filter>
  </defs>
  <g clip-path="url(#tileClip)">
    <rect x="{TILE_OFFSET}" y="{TILE_OFFSET}" width="{TILE}" height="{TILE}" fill="url(#brandSheen)"/>
    <path d="{path}" fill="none" stroke="url(#rimTL)" stroke-width="24" filter="url(#rimBlur)"/>
    <path d="{path}" fill="none" stroke="url(#rimBR)" stroke-width="24" filter="url(#rimBlur)"/>
  </g>
</svg>'''
    else:
        # macOS Sequoia / WhiteSur: very subtle edge highlight matching WhiteSur's clean finish.
        top_op = "0.14" if is_light else "0.08"
        bot_op = "0.10" if is_light else "0.14"
        svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{CANVAS}" height="{CANVAS}" viewBox="0 0 {CANVAS} {CANVAS}">
  <defs>
    <clipPath id="tileClip"><path d="{path}"/></clipPath>
    <linearGradient id="rimSeq" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="{top_op}"/>
      <stop offset="16%" stop-color="#ffffff" stop-opacity="0.02"/>
      <stop offset="86%" stop-color="#000000" stop-opacity="0.02"/>
      <stop offset="100%" stop-color="#000000" stop-opacity="{bot_op}"/>
    </linearGradient>
  </defs>
  <g clip-path="url(#tileClip)">
    <path d="{path}" fill="none" stroke="url(#rimSeq)" stroke-width="3"/>
  </g>
</svg>'''
    return render_svg_to_image(svg, CANVAS, CANVAS)


def find_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates: list[str] = []
    search_roots: list[Path] = []
    env_font = os.environ.get("SEQUOIA_ICON_FONT")
    if env_font:
        ep = Path(env_font)
        if ep.is_file():
            candidates.append(str(ep))
        elif ep.is_dir():
            search_roots.append(ep)
    for root in (
        "/run/current-system/sw/share/fonts",
        "/usr/share/fonts",
    ):
        p = Path(root)
        if p.exists():
            search_roots.append(p)
    for p in search_roots:
        for pat in (
            "**/SF-Pro-Rounded-Bold.otf",
            "**/SF-Pro-Display-Bold.otf",
            "**/SF-Pro-Text-Bold.otf",
            "**/SFProRounded-Bold.otf",
            "**/DejaVuSans-Bold.ttf",
        ):
            for match in p.glob(pat):
                candidates.append(str(match))
                break
    for cand in candidates:
        if Path(cand).is_file():
            try:
                return ImageFont.truetype(cand, size=size)
            except OSError:
                continue
    return ImageFont.load_default(size=size)


def render_text_glyph(text: str, is_light: bool, tint: str | None) -> Image.Image:
    label = text.strip()[:4]
    font_size = 420 if len(label) <= 1 else (340 if len(label) == 2 else 250)
    font = find_font(font_size)
    color = parse_hex(tint) if tint else ((28, 28, 30) if is_light else (255, 255, 255))
    canvas = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(canvas)
    bbox = draw.textbbox((0, 0), label, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (TILE - tw) / 2.0 - bbox[0]
    ty = (TILE - th) / 2.0 - bbox[1]
    draw.text((tx, ty), label, font=font, fill=(*color, 255))
    return trim_transparent(canvas)


def generate_icon(
    output: Path,
    *,
    foreground: Path | None = None,
    text: str | None = None,
    mode: str = "badge",
    scale: float = 0.72,
    offset_y: float = 0.0,
    background: str | Sequence[str] = "auto",
    tint: str | None = None,
    style: str = "sequoia",
    dark: bool = True,
    size: int = 512,
) -> None:
    if foreground is None and not text:
        raise ValueError("Either foreground or text must be provided")

    fg_img: Image.Image | None = None
    if foreground is not None:
        fg_img = load_source_image(foreground, CANVAS)

    resolved_mode = mode
    use_bleed = False
    if resolved_mode == "auto":
        if fg_img is not None and is_full_bleed(fg_img):
            resolved_mode = "crop"
        elif fg_img is not None and is_disc_badge(fg_img):
            resolved_mode = "crop"
            use_bleed = True
        else:
            resolved_mode = "badge"

    if resolved_mode == "crop":
        if fg_img is None:
            raise ValueError("mode='crop' requires a foreground image")
        if use_bleed:
            src = trim_transparent(fg_img, alpha_threshold=32)
            if tint:
                src = apply_tint(src, tint)
            filled = bleed_backdrop(src)
        else:
            # Strip outer drop-shadow/padding so existing squircle icons align 1:1 with the 896px tile.
            src = trim_transparent(fg_img, alpha_threshold=128)
            if tint:
                src = apply_tint(src, tint)
            sw, sh = src.size
            cover = max(TILE / sw, TILE / sh) * max(1.0, scale if scale > 1.0 else 1.0)
            nw, nh = max(TILE, int(round(sw * cover))), max(TILE, int(round(sh * cover)))
            resized = src.resize((nw, nh), Image.Resampling.LANCZOS)
            left = (nw - TILE) // 2
            top = (nh - TILE) // 2
            cropped = resized.crop((left, top, left + TILE, top + TILE))

            # Seamlessly fill any tiny corner gap when the source already has a slightly larger corner radius.
            underfill = cropped.resize((TILE // 8, TILE // 8), Image.Resampling.BILINEAR).resize(
                (TILE, TILE), Image.Resampling.BILINEAR
            )
            underfill.putalpha(255)
            filled = Image.alpha_composite(underfill, cropped)

        tile_layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        tile_layer.paste(filled, (TILE_OFFSET, TILE_OFFSET))
        mask = make_squircle_mask()
        tile_layer.putalpha(mask)

        lum = analyze_foreground_luminance(filled)
        is_light = lum > 0.72

        canvas = render_tile_shadow_only(style)
        canvas = Image.alpha_composite(canvas, tile_layer)
        rim = render_tile_rim_overlay(style, is_light)
        canvas = Image.alpha_composite(canvas, rim)
    else:
        if fg_img is not None:
            glyph = trim_transparent(fg_img)
            if tint:
                glyph = apply_tint(glyph, tint)
            lum = analyze_foreground_luminance(glyph)
            top_hex, bot_hex, is_light = resolve_background_gradient(background, style, dark, lum)
        else:
            top_hex, bot_hex, is_light = resolve_background_gradient(background, style, dark, None)
            glyph = render_text_glyph(text or "", is_light, tint)

        canvas = render_tile_base(top_hex, bot_hex, style, is_light)

        # Fit glyph inside TILE * scale box while preserving aspect ratio.
        box = max(64, int(round(TILE * scale)))
        gw, gh = glyph.size
        fit = min(box / max(1, gw), box / max(1, gh))
        nw, nh = max(1, int(round(gw * fit))), max(1, int(round(gh * fit)))
        glyph_resized = glyph.resize((nw, nh), Image.Resampling.LANCZOS)

        gx = (CANVAS - nw) // 2
        gy = (CANVAS - nh) // 2 + int(round(offset_y * TILE))

        # Soft drop shadow under glyph for macOS depth.
        shadow_alpha = glyph_resized.getchannel("A").point(lambda a: int(a * (0.18 if is_light else 0.28)))
        shadow_layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        shadow_solid = Image.new("RGBA", (nw, nh), (0, 0, 0, 255))
        shadow_solid.putalpha(shadow_alpha)
        shadow_layer.paste(shadow_solid, (gx, gy + 10))
        shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=14))

        # Clip shadow + glyph inside squircle in case scale > 1.0.
        mask = make_squircle_mask()
        shadow_layer.putalpha(ImageChops.multiply(shadow_layer.getchannel("A"), mask))
        canvas = Image.alpha_composite(canvas, shadow_layer)

        fg_layer = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
        fg_layer.paste(glyph_resized, (gx, gy))
        fg_layer.putalpha(ImageChops.multiply(fg_layer.getchannel("A"), mask))
        canvas = Image.alpha_composite(canvas, fg_layer)

        rim = render_tile_rim_overlay(style, is_light)
        canvas = Image.alpha_composite(canvas, rim)

    if size != CANVAS:
        canvas = canvas.resize((size, size), Image.Resampling.LANCZOS)

    output.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(output, format="PNG", optimize=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="sequoia-make-icon",
        description="Generate a macOS Sequoia or Tahoe squircle app icon.",
    )
    parser.add_argument("--foreground", "-f", type=Path, help="Input logo/image (SVG, PNG, JPEG, WebP, ICNS)")
    parser.add_argument("--text", "-t", type=str, help="Monogram/text glyph when no foreground image is given")
    parser.add_argument("--mode", choices=["auto", "badge", "crop"], default="badge", help="Layout mode")
    parser.add_argument("--scale", type=float, default=0.68, help="Foreground scale relative to tile (default: 0.68)")
    parser.add_argument("--offset-y", type=float, default=0.0, help="Vertical offset fraction of tile")
    parser.add_argument(
        "--bg",
        "--background",
        dest="background",
        default="auto",
        help="Tile background: auto, dark, light, #RRGGBB, or #TOP,#BOTTOM",
    )
    parser.add_argument("--tint", type=str, default=None, help="Optional #RRGGBB tint for monochrome glyphs")
    parser.add_argument("--style", choices=["sequoia", "tahoe"], default="sequoia", help="Icon design base")
    parser.add_argument("--light", action="store_true", help="Prefer light auto background")
    parser.add_argument("--size", type=int, default=512, help="Output PNG size in pixels (default: 512)")
    parser.add_argument("--output", "-o", type=Path, required=True, help="Output PNG path")

    args = parser.parse_args(argv)
    bg: str | list[str] = args.background
    if "," in args.background:
        bg = [part.strip() for part in args.background.split(",") if part.strip()]

    generate_icon(
        args.output,
        foreground=args.foreground,
        text=args.text,
        mode=args.mode,
        scale=args.scale,
        offset_y=args.offset_y,
        background=bg,
        tint=args.tint,
        style=args.style,
        dark=not args.light,
        size=args.size,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())

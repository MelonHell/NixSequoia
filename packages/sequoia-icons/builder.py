#!/usr/bin/env python3
"""Build the Sequoia-Icons overlay Freedesktop icon theme from a JSON manifest."""

from __future__ import annotations

import json
import os
import shutil
import sys
from pathlib import Path
from typing import Iterable

from PIL import Image

from make_icon import detect_image_kind, generate_icon, load_source_image


BASE_ICON_SUBDIRS = (
    "apps/scalable",
    "apps/512",
    "apps/256",
    "apps/128",
    "apps/64",
    "apps/48",
    "apps/32",
    "places/scalable",
    "preferences/scalable",
    "categories/scalable",
    "devices/scalable",
    "mimes/scalable",
)

HICOLOR_SIZE_ORDER = (
    "scalable",
    "512x512",
    "256x256",
    "192x192",
    "128x128",
    "96x96",
    "64x64",
    "48x48",
)


def index_base_icons(base_dirs: Iterable[Path]) -> dict[str, Path]:
    """Map exact icon stem -> file path across base icon themes in priority order."""
    found: dict[str, Path] = {}
    for theme_dir in base_dirs:
        if not theme_dir.is_dir():
            continue
        for sub in BASE_ICON_SUBDIRS:
            d = theme_dir / sub
            if not d.is_dir():
                continue
            for entry in os.scandir(d):
                name = entry.name
                if name.endswith(".svg"):
                    stem = name[:-4]
                elif name.endswith(".png"):
                    stem = name[:-4]
                else:
                    continue
                if stem not in found:
                    found[stem] = Path(entry.path)
    return found


def parse_desktop_entries(scan_dirs: Iterable[Path]) -> list[tuple[str, str]]:
    """Return (desktop_id, Icon=) pairs from visible desktop entries."""
    seen: set[tuple[str, str]] = set()
    ordered: list[tuple[str, str]] = []
    for share_dir in scan_dirs:
        apps_dir = share_dir / "applications"
        if not apps_dir.is_dir():
            continue
        for entry in sorted(os.scandir(apps_dir), key=lambda e: e.name):
            if not entry.name.endswith(".desktop"):
                continue
            desktop_id = entry.name[:-8]
            try:
                text = Path(entry.path).read_text(encoding="utf-8", errors="ignore")
            except OSError:
                continue
            in_main = False
            icon = ""
            hidden = False
            for raw in text.splitlines():
                line = raw.strip()
                if not line or line.startswith("#"):
                    continue
                if line.startswith("[") and line.endswith("]"):
                    in_main = line == "[Desktop Entry]"
                    continue
                if not in_main or "=" not in line:
                    continue
                key, val = line.split("=", 1)
                key = key.strip()
                val = val.strip()
                if key == "Icon" and not icon:
                    icon = val
                elif key in ("NoDisplay", "Hidden") and val.lower() == "true":
                    hidden = True
            if hidden or not icon or "/" in icon or icon.endswith("-symbolic"):
                continue
            pair = (desktop_id, icon)
            if pair not in seen:
                seen.add(pair)
                ordered.append(pair)
    return ordered


def parse_desktop_icons(scan_dirs: Iterable[Path]) -> list[str]:
    """Return unique Icon= names from visible desktop entries."""
    seen: set[str] = set()
    ordered: list[str] = []
    for _, icon in parse_desktop_entries(scan_dirs):
        if icon not in seen:
            seen.add(icon)
            ordered.append(icon)
    return ordered


def find_hicolor_source(icon_name: str, scan_dirs: Iterable[Path]) -> Path | None:
    """Locate the highest-resolution source image for icon_name in hicolor or pixmaps."""
    for share_dir in scan_dirs:
        hicolor = share_dir / "icons" / "hicolor"
        if hicolor.is_dir():
            for size_dir in HICOLOR_SIZE_ORDER:
                apps = hicolor / size_dir / "apps"
                if not apps.is_dir():
                    continue
                for ext in (".svg", ".png"):
                    cand = apps / f"{icon_name}{ext}"
                    if cand.is_file():
                        return cand
        pixmaps = share_dir / "pixmaps"
        if pixmaps.is_dir():
            for ext in (".svg", ".png", ".jpg", ".jpeg", ".webp"):
                cand = pixmaps / f"{icon_name}{ext}"
                if cand.is_file():
                    return cand
    return None


def install_source_icon(icon_name: str, src_path: Path, scalable_dir: Path, png_dir: Path) -> None:
    if not src_path.exists():
        raise FileNotFoundError(f"Icon override source for {icon_name!r} does not exist: {src_path}")
    if detect_image_kind(src_path) == "svg":
        dst = scalable_dir / f"{icon_name}.svg"
        shutil.copyfile(src_path, dst)
        return
    img = load_source_image(src_path, 512)
    if img.width > 512 or img.height > 512:
        img.thumbnail((512, 512), Image.Resampling.LANCZOS)
    # Normalize non-square raster into centered square canvas
    if img.width != img.height:
        side = max(img.width, img.height)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(img, ((side - img.width) // 2, (side - img.height) // 2))
        img = sq
    img.save(png_dir / f"{icon_name}.png", format="PNG", optimize=True)


def write_index_theme(theme_dir: Path, theme_name: str, inherits: list[str], comment: str) -> None:
    content = "\n".join(
        [
            "[Icon Theme]",
            f"Name={theme_name}",
            f"Comment={comment}",
            f"Inherits={','.join(inherits)}",
            "Example=folder",
            "FollowsColorScheme=true",
            "Directories=apps/scalable,apps/512,places/symbolic,devices/symbolic,actions/symbolic,actions/scalable",
            "",
            "[apps/scalable]",
            "Context=Applications",
            "Size=64",
            "MinSize=16",
            "MaxSize=512",
            "Type=Scalable",
            "",
            "[apps/512]",
            "Context=Applications",
            "Size=512",
            "MinSize=16",
            "MaxSize=512",
            "Type=Scalable",
            "",
            "[places/symbolic]",
            "Context=Places",
            "Size=16",
            "MinSize=8",
            "MaxSize=512",
            "Type=Scalable",
            "",
            "[devices/symbolic]",
            "Context=Devices",
            "Size=16",
            "MinSize=8",
            "MaxSize=512",
            "Type=Scalable",
            "",
            "[actions/symbolic]",
            "Context=Actions",
            "Size=16",
            "MinSize=8",
            "MaxSize=512",
            "Type=Scalable",
            "",
            "[actions/scalable]",
            "Context=Actions",
            "Size=16",
            "MinSize=8",
            "MaxSize=512",
            "Type=Scalable",
            "",
        ]
    )
    (theme_dir / "index.theme").write_text(content, encoding="utf-8")


def render_symbolic_svg(path_data: str, dark: bool) -> str:
    color = "#eff0f1" if dark else "#232629"
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">\n'
        "  <defs>\n"
        f'    <style id="current-color-scheme" type="text/css">.ColorScheme-Text {{ color: {color}; }}</style>\n'
        "  </defs>\n"
        f'  <path class="ColorScheme-Text" fill="currentColor" d="{path_data}"/>\n'
        "</svg>\n"
    )


def install_symbolic_glyphs(theme_dir: Path, dark: bool) -> None:
    spec_path = Path(__file__).with_name("symbolic-glyphs.json")
    spec = json.loads(spec_path.read_text(encoding="utf-8"))
    glyphs: dict[str, str] = spec["glyphs"]

    places_dir = theme_dir / "places" / "symbolic"
    devices_dir = theme_dir / "devices" / "symbolic"
    actions_sym_dir = theme_dir / "actions" / "symbolic"
    actions_dir = theme_dir / "actions" / "scalable"
    for d in (places_dir, devices_dir, actions_sym_dir, actions_dir):
        d.mkdir(parents=True, exist_ok=True)

    rendered = {name: render_symbolic_svg(path_data, dark) for name, path_data in glyphs.items()}

    for icon_name, glyph_key in spec.get("placesSymbolic", {}).items():
        (places_dir / f"{icon_name}.svg").write_text(rendered[glyph_key], encoding="utf-8")

    for icon_name, glyph_key in spec.get("devicesSymbolic", {}).items():
        (devices_dir / f"{icon_name}.svg").write_text(rendered[glyph_key], encoding="utf-8")

    for icon_name, glyph_key in spec.get("actions", {}).items():
        svg = rendered[glyph_key]
        (actions_dir / f"{icon_name}.svg").write_text(svg, encoding="utf-8")
        sym_name = icon_name if icon_name.endswith("-symbolic") else f"{icon_name}-symbolic"
        (actions_sym_dir / f"{sym_name}.svg").write_text(svg, encoding="utf-8")


def main() -> int:
    if len(sys.argv) != 3:
        print(f"Usage: {sys.argv[0]} <manifest.json> <output-root>", file=sys.stderr)
        return 2

    manifest = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    out_root = Path(sys.argv[2])

    theme_name: str = manifest["themeName"]
    style: str = manifest["style"]
    dark: bool = bool(manifest["dark"])
    inherits: list[str] = manifest["inherits"]
    base_theme_dirs = [Path(p) for p in manifest["baseThemeDirs"]]
    dark_apps_dir = Path(manifest["darkAppsDir"]) if manifest.get("darkAppsDir") else None
    overrides: dict = manifest.get("overrides", {})
    auto_wrap: bool = bool(manifest.get("autoWrapMissing", False))
    scan_dirs = [Path(p) for p in manifest.get("scanDirs", [])]
    auto_wrap_exclude = set(manifest.get("autoWrapExclude", []))

    theme_dir = out_root / "share" / "icons" / theme_name
    scalable_dir = theme_dir / "apps" / "scalable"
    png_dir = theme_dir / "apps" / "512"
    scalable_dir.mkdir(parents=True, exist_ok=True)
    png_dir.mkdir(parents=True, exist_ok=True)

    comment = (
        f"NixSequoia overlay icon theme ({style} base, {'dark' if dark else 'light'})"
    )
    write_index_theme(theme_dir, theme_name, inherits, comment)
    install_symbolic_glyphs(theme_dir, dark)

    base_icons = index_base_icons(base_theme_dirs)

    # 1. Explicit declarative overrides
    for icon_name, spec in sorted(overrides.items()):
        alias = spec.get("alias")
        variant = spec.get("variant")
        source = spec.get("source")
        gen = spec.get("generate")

        has_base_lookup = alias is not None or variant is not None
        chosen = sum(1 for x in (has_base_lookup, source is not None, gen is not None) if x)
        if chosen != 1:
            raise ValueError(
                f"sequoia.icons.overrides.{icon_name!r} must specify exactly one of "
                f"'alias'/'variant', 'source', or 'generate'"
            )

        if has_base_lookup:
            lookup = alias or icon_name
            target = base_icons.get(lookup)
            if target is None:
                raise KeyError(
                    f"sequoia.icons.overrides.{icon_name!r} lookup {lookup!r} "
                    f"was not found in base icon themes: {[str(p) for p in base_theme_dirs]}"
                )
            if variant == "dark":
                if dark_apps_dir and dark_apps_dir.is_dir():
                    real_name = target.resolve().name
                    cand = dark_apps_dir / real_name
                    if not cand.is_file():
                        cand = dark_apps_dir / f"{lookup}.svg"
                    if cand.is_file():
                        target = cand
                    else:
                        print(
                            f"sequoia-icons: no dark variant for {icon_name!r} ({real_name}), using base icon",
                            file=sys.stderr,
                        )
                else:
                    print(
                        f"sequoia-icons: variant='dark' for {icon_name!r} requires style='tahoe'; using base icon",
                        file=sys.stderr,
                    )
            ext = target.suffix.lower()
            dst_dir = scalable_dir if ext == ".svg" else png_dir
            os.symlink(target, dst_dir / f"{icon_name}{ext}")
        elif source is not None:
            install_source_icon(icon_name, Path(source), scalable_dir, png_dir)
        elif gen is not None:
            fg = Path(gen["foreground"]) if gen.get("foreground") else None
            generate_icon(
                png_dir / f"{icon_name}.png",
                foreground=fg,
                text=gen.get("text"),
                mode=gen.get("mode", "badge"),
                scale=float(gen.get("scale", 0.68)),
                offset_y=float(gen.get("offsetY", 0.0)),
                background=gen.get("background", "auto"),
                tint=gen.get("tint"),
                style=gen.get("style") or style,
                dark=dark,
                size=512,
            )

    # 2. Automatic squircle fallback wrapping for uncovered desktop app icons
    if auto_wrap and scan_dirs:
        wrapped = 0
        for icon_name in parse_desktop_icons(scan_dirs):
            if icon_name in overrides or icon_name in auto_wrap_exclude:
                continue
            if icon_name in base_icons:
                continue
            src = find_hicolor_source(icon_name, scan_dirs)
            if src is None:
                continue
            try:
                generate_icon(
                    png_dir / f"{icon_name}.png",
                    foreground=src,
                    mode="auto",
                    scale=0.72,
                    background="auto",
                    style=style,
                    dark=dark,
                    size=512,
                )
                wrapped += 1
            except Exception as exc:  # noqa: BLE001
                print(
                    f"sequoia-icons: skipping auto-wrap for {icon_name!r} ({src}): {exc}",
                    file=sys.stderr,
                )
        print(f"sequoia-icons: auto-wrapped {wrapped} uncovered app icon(s) ({style})", file=sys.stderr)

    # 3. Mirror overlay icons under their desktop ID when desktop_id != Icon=
    #    (e.g. code.desktop -> Icon=vscode, org.kde.plasma-systemmonitor -> utilities-system-monitor)
    #    so KWin's Alt-Tab desktopFileName lookup hits the exact same override as the Dock.
    if scan_dirs:
        for desktop_id, icon_name in parse_desktop_entries(scan_dirs):
            if desktop_id == icon_name:
                continue
            if (scalable_dir / f"{desktop_id}.svg").exists() or (png_dir / f"{desktop_id}.png").exists():
                continue
            if (scalable_dir / f"{icon_name}.svg").exists():
                os.symlink(f"{icon_name}.svg", scalable_dir / f"{desktop_id}.svg")
            elif (png_dir / f"{icon_name}.png").exists():
                os.symlink(f"{icon_name}.png", png_dir / f"{desktop_id}.png")

    return 0


if __name__ == "__main__":
    sys.exit(main())

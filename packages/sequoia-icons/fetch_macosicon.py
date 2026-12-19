#!/usr/bin/env python3
"""Fetch an icon (.icns / .png) from macosicons.com by ID, page URL, or direct asset URL."""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path


USER_AGENT = "NixSequoia/1.0 (+https://github.com/MelonHell/NixSequoia)"
DIRECT_EXTS = (".icns", ".png", ".svg", ".webp", ".jpg", ".jpeg")


def http_get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=30) as resp:
        return resp.read()


def parse_ref(ref: str) -> tuple[str, str]:
    """Return (kind, value) where kind is 'direct' or 'id'."""
    s = ref.strip()
    if not s:
        raise ValueError("Empty macosicons reference")

    parsed = urllib.parse.urlparse(s)
    if parsed.scheme in ("http", "https"):
        path_lower = parsed.path.lower()
        if any(path_lower.endswith(ext) for ext in DIRECT_EXTS):
            return ("direct", s)

        # Page URL formats:
        #   https://macosicons.com/icon/<slug>-<id>
        #   https://macosicons.com/icon/<id>
        #   https://macosicons.com/#/u/icons/<id>
        #   https://macosicons.com/u/icons/<id>
        combined = parsed.path
        if parsed.fragment:
            combined = combined.rstrip("/") + "/" + parsed.fragment.lstrip("/")
        m = re.search(r"/(?:icon|icons)/([^/?#]+)", combined)
        if not m:
            raise ValueError(f"Could not extract macosicons.com icon ID from URL: {ref!r}")
        token = m.group(1)
        oid = token.rsplit("-", 1)[-1] if "-" in token else token
        return ("id", oid)

    # Bare ID or slug-ID
    oid = s.rsplit("-", 1)[-1] if "-" in s else s
    if not re.fullmatch(r"[A-Za-z0-9_]+", oid):
        raise ValueError(f"Invalid macosicons.com icon ID: {ref!r}")
    return ("id", oid)


def resolve_asset_from_page(oid: str) -> tuple[str, str]:
    """Fetch macosicons.com/icon/<oid> and return (download_url, app_slug)."""
    page_url = f"https://macosicons.com/icon/{oid}"
    html = http_get(page_url).decode("utf-8", "ignore")

    m = re.search(r'<script[^>]+id="__NUXT_DATA__"[^>]*>(.*?)</script>', html, re.S)
    if m:
        arr = json.loads(m.group(1))
        for item in arr:
            if not isinstance(item, dict) or "icnsUrl" not in item:
                continue
            ref_id = item.get("objectID") if "objectID" in item else item.get("objectId")
            val_id = arr[ref_id] if isinstance(ref_id, int) else ref_id
            if val_id != oid:
                continue

            def deref(key: str) -> str | None:
                v = item.get(key)
                if isinstance(v, int) and 0 <= v < len(arr):
                    v = arr[v]
                return v if isinstance(v, str) and v.startswith("http") else None

            slug_v = item.get("appSlug")
            if isinstance(slug_v, int) and 0 <= slug_v < len(arr):
                slug_v = arr[slug_v]
            app_slug = slug_v if isinstance(slug_v, str) and slug_v else oid

            for key in ("icnsUrl", "iOSUrl", "lowResPngUrl"):
                url = deref(key)
                if url:
                    return (url, app_slug)

    # Fallback regex search for an asset URL referencing this exact ID.
    escaped_id = re.escape(oid)
    for ext in ("icns", "png", "webp"):
        pat = rf"https:(?:\\u002F|/){{2}}[^\"'<> ]+{escaped_id}[^\"'<> ]*\.{ext}"
        hit = re.search(pat, html)
        if hit:
            return (hit.group(0).replace("\\u002F", "/"), oid)

    raise RuntimeError(f"Could not find download URL for macosicons.com ID {oid!r} on {page_url}")


def download_macosicon(ref: str) -> tuple[bytes, str, str, str]:
    """Return (raw_bytes, asset_url, normalized_id_or_url, suggested_app_slug)."""
    kind, val = parse_ref(ref)
    if kind == "direct":
        data = http_get(val)
        stem = Path(urllib.parse.urlparse(val).path).stem
        return (data, val, val, stem or "app")
    asset_url, app_slug = resolve_asset_from_page(val)
    data = http_get(asset_url)
    return (data, asset_url, val, app_slug)


def sri_sha256(data: bytes) -> str:
    digest = hashlib.sha256(data).digest()
    return "sha256-" + base64.b64encode(digest).decode("ascii")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        prog="sequoia-fetch-macosicon",
        description="Download an icon from macosicons.com and print its Nix override snippet.",
    )
    parser.add_argument("ref", help="macosicons.com icon ID, icon page URL, or direct .icns/.png URL")
    parser.add_argument("--output", "-o", type=Path, default=None, help="Write downloaded icon bytes to this path")
    parser.add_argument("--app-id", type=str, default=None, help="Icon= name for the printed Nix snippet")
    parser.add_argument("--quiet", "-q", action="store_true", help="Suppress snippet output (for Nix FOD builds)")
    args = parser.parse_args(argv)

    data, asset_url, norm_val, app_slug = download_macosicon(args.ref)
    if args.output is not None:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_bytes(data)

    if not args.quiet:
        sri = sri_sha256(data)
        kind, _ = parse_ref(args.ref)
        app_id = args.app_id or app_slug
        key_line = f'url = "{norm_val}";' if kind == "direct" else f'id = "{norm_val}";'
        print(f"# Resolved asset: {asset_url} ({len(data)} bytes)")
        print(f'sequoia.icons.overrides."{app_id}".macosIcons = {{')
        print(f"  {key_line}")
        print(f'  hash = "{sri}";')
        print("};")

    return 0


if __name__ == "__main__":
    sys.exit(main())

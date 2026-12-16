"""Check the shell's translations, appearance data, and QML dependencies."""

import json
import re
import sys
from pathlib import Path


def entries(data, prefix=""):
    for key, value in data.items():
        name = prefix + key
        if isinstance(value, dict):
            yield from entries(value, name + ".")
        else:
            yield name, value


def check_keys(label, actual, expected):
    if actual != expected:
        sys.exit(f"{label}: missing {sorted(expected - actual)}, extra {sorted(actual - expected)}")


def check_translations(directory, qml):
    keys = {"nativeName", *re.findall(r"\bI18n\.strings\.(\w+)", qml)}
    placeholders = {}
    files = sorted(directory.glob("*.qml.json"))
    if not files:
        sys.exit(f"{directory}: no translations found")
    for path in files:
        values = dict(entries(json.loads(path.read_text())))
        check_keys(path, values.keys(), keys)
        for key, value in values.items():
            if not isinstance(value, str) or not value.strip():
                sys.exit(f"{path}: empty or invalid {key}")
            args = sorted(re.findall(r"%[1-9]\d*", value))
            if placeholders.setdefault(key, args) != args:
                sys.exit(f"{path}: substitution parameters differ for {key}")


def check_appearance(design, qml):
    path = design / "Appearance.mjs"
    data = json.loads(path.read_text().removeprefix("export default "))
    schemes = data["schemes"]
    if data["defaultScheme"] not in schemes:
        sys.exit(f"{path}: defaultScheme does not name an available scheme")
    expected_keys = dict(entries(schemes[data["defaultScheme"]])).keys()
    metric_keys = dict(entries(data["metrics"])).keys()
    used_metrics = set(re.findall(r"\bTheme\.metrics\.([\w.]+)", qml))
    if missing := used_metrics - metric_keys:
        sys.exit(f"{path}: missing shell metrics {sorted(missing)}")
    ui = data["ui"]
    # Theme.qml adds these roles on top of ui from the older metrics keys: Object.assign({ role: ... }, ui.<group>).
    theme = (design / "Theme.qml").read_text()
    ui_aliases = {group: set(re.findall(r"(\w+):", block))
                  for group, block in re.findall(r"property var (\w+): Object\.assign\(\{(.*?)\}, ui\.\1\)", theme, re.S)}
    for group, name in sorted(set(re.findall(r"\bTheme\.(type|space|radius|size|motion|delay|focus)\.(\w+)", qml))):
        if name not in ui.get(group, {}) and name not in ui_aliases.get(group, set()):
            sys.exit(f"{path}: missing ui role {group}.{name}")
    used_palette = set(re.findall(r"\bTheme\.palette\.([\w.]+)", qml))
    used_palette.update(re.findall(r"\btokens\.([\w.]+)", (design / "ShellPalette.qml").read_text()))
    used_materials = set(re.findall(r"(?<![\w.])(?:Theme\.)?materials\.([\w.]+)", qml))
    for name, scheme in schemes.items():
        label = f"{path} ({name})"
        values = dict(entries(scheme))
        check_keys(label, values.keys(), expected_keys)
        if missing := used_palette - dict(entries(scheme["palette"])).keys():
            sys.exit(f"{label}: missing palette roles {sorted(missing)}")
        check_keys(label, dict(entries(scheme["materials"])).keys(), used_materials)
        for key, value in values.items():
            if key.endswith("Opacity"):
                if type(value) not in (int, float) or not 0 <= value <= 1:
                    sys.exit(f"{label}: invalid opacity for {key}")
            elif key == "materials.dock.additiveStroke":
                if not isinstance(value, bool):
                    sys.exit(f"{label}: invalid additiveStroke")
            elif key.startswith(("palette.", "materials.", "highContrast.", "session.", "frame.")):
                if not isinstance(value, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", value):
                    sys.exit(f"{label}: invalid color for {key}")
            elif key.startswith("assets.") and (not isinstance(value, str) or not value.strip()):
                sys.exit(f"{label}: missing asset for {key}")
        if not isinstance(scheme["dark"], bool):
            sys.exit(f"{label}: dark must be a boolean")
        contrast = scheme["highContrast"]
        if contrast["glassTintOpacity"] != 1:
            sys.exit(f"{label}: high contrast popups require an opaque background")
        for surface in (contrast["menuBarTint"], scheme["palette"]["surface"]["popover"],
                        scheme["palette"]["surface"]["menu"]):
            for text in (scheme["palette"]["text"]["label"], contrast["secondaryLabel"], contrast["tertiaryLabel"]):
                if contrast_ratio(text, surface) < 4.5:
                    sys.exit(f"{label}: insufficient high contrast for {text} on {surface}")


def contrast_ratio(text, surface):
    def rgb(color):
        return [int(color[i:i + 2], 16) / 255 for i in range(len(color) - 6, len(color), 2)]

    def luminance(channels):
        return sum(weight * (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
                   for c, weight in zip(channels, (0.2126, 0.7152, 0.0722)))

    alpha = int(text[1:3], 16) / 255 if len(text) == 9 else 1
    background = rgb(surface)
    foreground = [alpha * f + (1 - alpha) * b for f, b in zip(rgb(text), background)]
    low, high = sorted((luminance(background), luminance(foreground)))
    return (high + 0.05) / (low + 0.05)


def check_design_dependencies(design):
    shell_import = re.compile(r'^\s*import\s+(?:"([^"]+)"|(qs\.\w+(?:\.\w+)*))', re.MULTILINE)
    for path in design.rglob("*.qml"):
        for relative_path, module in shell_import.findall(path.read_text()):
            if module and module != "qs.design":
                sys.exit(f"{path}: design imports shell module {module}")
            if relative_path and not (path.parent / relative_path).resolve().is_relative_to(design.resolve()):
                sys.exit(f"{path}: design imports outside its directory")

    qmldir = design / "qmldir"
    registered = set(re.findall(r"\s(\S+\.qml)\s*$", qmldir.read_text(), re.MULTILINE))
    check_keys(qmldir, registered, {path.name for path in design.glob("*.qml")})


# Literals in modules/ may only go down: new values belong in Theme tokens or a kit component.
# A number anywhere in the value counts, not only a leading one: "a ? 100 : 200" is two literals.
# Half of the height (a pill) and -1 (a protocol sentinel) are not styling.
NUMBER = r"[^\n;}]*?(?<![\w.\-])(?<!/ )\d"
RATCHET_PATTERNS = {
    "radius": (r"\bradius:" + NUMBER, "numeric radius, use Theme.radius"),
    "pixelSize": (r"\bpixelSize:" + NUMBER, "numeric font size, use Theme.type or ShellText"),
    "timing": (r"\b(?:duration|interval|delay):" + NUMBER, "numeric duration or delay, use Theme.motion or Theme.delay"),
    "fusionImport": (r"QtQuick\.Controls\.Fusion", "Fusion controls import"),
    "fontFamily": (r"\bfont\.family\b|\bfamily:", "font family outside design/, use ShellText or ShellTextField"),
    "qtAlpha": (r"\bQt\.alpha\b", "surface fill formula outside design/, use PopupSurface, Callout or Theme.glass"),
}


def check_controls_imports(modules, allowed, ceilings_path):
    importing = {
        str(path.relative_to(modules))
        for path in modules.rglob("*.qml")
        if re.search(r"^\s*import\s+QtQuick\.Controls", path.read_text(), re.MULTILINE)
    }
    if new := importing - set(allowed):
        sys.exit(f"{sorted(new)} import QtQuick.Controls: modules/ use kit types; a file that cannot is listed with its reason in {ceilings_path.name}")
    if stale := set(allowed) - importing:
        sys.exit(f"{ceilings_path.name}: {sorted(stale)} no longer import QtQuick.Controls, remove them from controlsImportAllowed")


def check_ratchet(modules, ceilings_path):
    ceilings = json.loads(ceilings_path.read_text())
    check_controls_imports(modules, ceilings.pop("controlsImportAllowed"), ceilings_path)
    check_keys(ceilings_path, set(ceilings), set(RATCHET_PATTERNS))
    for name, (pattern, advice) in RATCHET_PATTERNS.items():
        found = {}
        for path in sorted(modules.rglob("*.qml")):
            if count := len(re.findall(pattern, path.read_text())):
                found[str(path.relative_to(modules))] = count
        total = sum(found.values())
        if total > ceilings[name]:
            sys.exit(f"{ceilings_path.name}: {name} grew to {total} (ceiling {ceilings[name]}): {advice}; found in {found}")
        if total < ceilings[name]:
            sys.exit(f"{ceilings_path.name}: {name} fell to {total}, lower its ceiling from {ceilings[name]}")


root = Path(sys.argv[1])
qml = "\n".join(path.read_text() for path in root.rglob("*.qml"))
check_translations(root / "i18n/catalogs", qml)
check_appearance(root / "design", qml)
check_design_dependencies(root / "design")
check_ratchet(root / "modules", Path(sys.argv[2]))

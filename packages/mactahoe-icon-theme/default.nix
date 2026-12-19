{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  gtk3,
  hicolor-icon-theme,
  jdupes,
}:

stdenvNoCC.mkDerivation {
  pname = "mactahoe-icon-theme";
  version = "2026-11-28";

  # Built from Scrimas/MacOS-Like (MacTahoe + unified prebuilt Light app tiles:
  # consistent Tahoe shadow, warm light tiles, brand gradients and corner glass rim
  # across all app icons, paired with MacTahoe-dark system/symbolic icons).
  src = fetchFromGitHub {
    owner = "Scrimas";
    repo = "MacOS-Like";
    rev = "a5f16dac25accc3b491b041c4d8bd1dd72141a56";
    hash = "sha256-pbimUY8OxW00O8rSyPVjMWOo+uGI4iEJHNs+JhzEYUk=";
  };

  nativeBuildInputs = [
    gtk3
    jdupes
  ];

  buildInputs = [ hicolor-icon-theme ];

  dontPatchELF = true;
  dontRewriteSymlinks = true;
  dontDropIconThemeCache = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/icons"
    cp -a vendor/MacTahoe vendor/MacTahoe-dark "$out/share/icons/"
    chmod -R u+w "$out/share/icons"

    # Drop bundled cursors (apple-cursor provides the system cursor theme).
    rm -rf \
      "$out/share/icons/MacTahoe/cursors" \
      "$out/share/icons/MacTahoe/cursors_scalable" \
      "$out/share/icons/MacTahoe-dark/cursors" \
      "$out/share/icons/MacTahoe-dark/cursors_scalable"

    # Overlay Scrimas/MacOS-Like unified Light Tahoe app tiles onto MacTahoe/apps/scalable.
    # MacTahoe-dark/apps/scalable symlinks to ../../MacTahoe/apps/scalable, so both variants
    # get consistent non-darkened Tahoe app icons while keeping dark symbolic/UI icons in -dark.
    cp -f prebuilt/Light/apps/scalable/*.svg "$out/share/icons/MacTahoe/apps/scalable/"

    # Also ship MacOS-Like prebuilt Dark app tiles so individual apps can opt into dark tiles
    # via `sequoia.icons.overrides.<icon>.variant = "dark"`.
    mkdir -p "$out/share/sequoia/tahoe-dark-apps"
    cp -f prebuilt/Dark/apps/scalable/*.svg "$out/share/sequoia/tahoe-dark-apps/"

    find "$out/share/icons" -xtype l -delete
    jdupes --link-soft --recurse "$out/share"

    gtk-update-icon-cache --quiet --force "$out/share/icons/MacTahoe"
    gtk-update-icon-cache --quiet --force "$out/share/icons/MacTahoe-dark"

    runHook postInstall
  '';

  meta = {
    description = "Unified macOS Tahoe icon theme (MacTahoe + MacOS-Like prebuilt Light tiles)";
    homepage = "https://github.com/Scrimas/MacOS-Like";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
}

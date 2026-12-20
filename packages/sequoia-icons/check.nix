{
  callPackage,
  python3,
  runCommand,
  whitesur-icon-theme,
}:

let
  py = python3.withPackages (ps: [ ps.pillow ]);
  whitesur = whitesur-icon-theme.override { themeVariants = [ "default" ]; };
  makeIcon = callPackage ./make-icon.nix { };

  fakeShare = runCommand "fake-xdg-share" { nativeBuildInputs = [ py ]; } ''
    mkdir -p "$out/share/applications" "$out/share/icons/hicolor/scalable/apps" "$out/share/icons/hicolor/256x256/apps"

    cat > "$out/share/icons/hicolor/scalable/apps/uncovered-badge.svg" <<'EOF'
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
      <circle cx="32" cy="32" r="22" fill="#38bdf8"/>
    </svg>
    EOF

    ${py}/bin/python3 -c '
    from PIL import Image
    im = Image.new("RGBA", (256, 256), (40, 120, 220, 255))
    im.save("'"$out"'/share/icons/hicolor/256x256/apps/uncovered-fullbleed.png")
    '

    cat > "$out/share/applications/uncovered-badge.desktop" <<'EOF'
    [Desktop Entry]
    Type=Application
    Name=Uncovered Badge
    Icon=uncovered-badge
    EOF

    cat > "$out/share/applications/uncovered-fullbleed.desktop" <<'EOF'
    [Desktop Entry]
    Type=Application
    Name=Uncovered Fullbleed
    Icon=uncovered-fullbleed
    EOF

    cat > "$out/share/applications/dolphin-covered.desktop" <<'EOF'
    [Desktop Entry]
    Type=Application
    Name=Dolphin
    Icon=org.kde.dolphin
    EOF
  '';

  builtTheme = callPackage ./. {
    themeName = "Sequoia-Icons-Dark";
    style = "sequoia";
    dark = true;
    inherits = [
      "WhiteSur-dark"
      "breeze-dark"
      "hicolor"
    ];
    baseThemeDirs = [ "${whitesur}/share/icons/WhiteSur-dark" ];
    autoWrapMissing = true;
    scanDirs = [ "${fakeShare}/share" ];
    overrides = {
      "com.discord.libdiscord".alias = "discord";
      "custom-svg".source = "${fakeShare}/share/icons/hicolor/scalable/apps/uncovered-badge.svg";
      "custom-badge".generate = {
        foreground = "${fakeShare}/share/icons/hicolor/scalable/apps/uncovered-badge.svg";
        mode = "badge";
        scale = 0.68;
        background = "dark";
      };
      "custom-monogram".generate = {
        text = "SQ";
        background = [
          "#3B82F6"
          "#1D4ED8"
        ];
      };
      "custom-tahoe-crop".generate = {
        foreground = "${fakeShare}/share/icons/hicolor/256x256/apps/uncovered-fullbleed.png";
        mode = "crop";
        style = "tahoe";
      };
    };
  };
in
runCommand "check-sequoia-icons"
  {
    nativeBuildInputs = [
      py
      makeIcon
    ];
  }
  ''
    theme="${builtTheme}/share/icons/Sequoia-Icons-Dark"
    test -f "$theme/index.theme"
    test -f "$theme/icon-theme.cache"
    grep -q "^Inherits=WhiteSur-dark,breeze-dark,hicolor$" "$theme/index.theme"
    # Never restrict KDE-Extensions to .svg only, or KIconLoader skips apps/512/*.png overrides.
    ! grep -q "^KDE-Extensions=" "$theme/index.theme"

    test -L "$theme/apps/scalable/com.discord.libdiscord.svg"
    test -e "$theme/apps/scalable/com.discord.libdiscord.svg"
    test -f "$theme/apps/scalable/custom-svg.svg"

    # Bundled macOS SF Symbols monochrome places & actions glyphs
    for rel in \
      places/symbolic/user-home-symbolic.svg \
      places/symbolic/user-trash-symbolic.svg \
      places/symbolic/folder-pictures-symbolic.svg \
      places/symbolic/document-open-recent-symbolic.svg \
      devices/symbolic/drive-harddisk-symbolic.svg \
      devices/symbolic/drive-removable-media-usb-symbolic.svg \
      actions/scalable/view-list-icons.svg \
      actions/scalable/go-previous.svg \
      actions/symbolic/go-previous-symbolic.svg
    do
      test -f "$theme/$rel"
      grep -q "ColorScheme-Text" "$theme/$rel"
    done

    # Already covered in WhiteSur-dark -> must not be duplicated by autoWrapMissing
    test ! -e "$theme/apps/512/org.kde.dolphin.png"

    ${py}/bin/python3 -c '
    from pathlib import Path
    from PIL import Image

    theme = Path("'"$theme"'")
    for name in (
        "custom-badge.png",
        "custom-monogram.png",
        "custom-tahoe-crop.png",
        "uncovered-badge.png",
        "uncovered-fullbleed.png",
    ):
        p = theme / "apps" / "512" / name
        assert p.is_file(), f"missing {p}"
        with Image.open(p) as im:
            assert im.size == (512, 512), f"{name}: unexpected size {im.size}"
            assert im.mode == "RGBA", f"{name}: unexpected mode {im.mode}"
            # Corners outside the Apple HIG squircle must remain transparent
            assert im.getpixel((2, 2))[3] == 0, f"{name}: corner is not transparent"
            # Center of the tile must be opaque
            assert im.getpixel((256, 256))[3] > 200, f"{name}: center is transparent"
    '

    # Exercise standalone CLI tool in both styles
    sequoia-make-icon --text "NV" --bg "#10B981,#047857" --style sequoia -o cli-seq.png
    sequoia-make-icon --foreground "${fakeShare}/share/icons/hicolor/scalable/apps/uncovered-badge.svg" --bg dark --style tahoe -o cli-tah.png
    test -s cli-seq.png
    test -s cli-tah.png

    touch "$out"
  ''

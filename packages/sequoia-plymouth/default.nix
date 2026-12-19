{
  lib,
  librsvg,
  plymouth,
  python3,
  runCommand,
}:

let
  # SF Symbols 6 Apple silhouette path (16x16 viewBox), matching quickshell/design/StatusSymbol.qml.
  appleSvg = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="256" height="256">
      <path fill="#ffffff" d="M 8.20,3.69 C 8.56,3.69 8.94,3.58 9.35,3.37 C 9.76,3.15 10.09,2.88 10.36,2.56 C 10.61,2.26 10.81,1.91 10.97,1.52 C 11.13,1.13 11.21,0.73 11.21,0.32 C 11.21,0.20 11.20,0.09 11.18,0.00 C 10.78,0.01 10.36,0.13 9.92,0.36 C 9.48,0.59 9.11,0.87 8.82,1.22 C 8.60,1.47 8.39,1.79 8.22,2.18 C 8.04,2.57 7.95,2.97 7.95,3.38 C 7.95,3.45 7.95,3.50 7.96,3.56 C 7.96,3.61 7.97,3.65 7.98,3.67 C 8.05,3.69 8.12,3.69 8.20,3.69 Z M 5.66,16.00 C 5.99,16.00 6.27,15.94 6.52,15.83 C 6.76,15.72 7.02,15.61 7.29,15.50 C 7.56,15.39 7.90,15.34 8.31,15.34 C 8.73,15.34 9.06,15.39 9.31,15.50 C 9.56,15.61 9.80,15.71 10.03,15.82 C 10.27,15.93 10.56,15.98 10.93,15.98 C 11.47,15.98 11.94,15.77 12.33,15.36 C 12.72,14.95 13.08,14.50 13.41,14.01 C 13.80,13.45 14.08,12.93 14.25,12.47 C 14.41,12.01 14.50,11.77 14.51,11.74 C 14.49,11.73 14.38,11.67 14.16,11.55 C 13.95,11.44 13.70,11.25 13.42,11.00 C 13.14,10.75 12.90,10.42 12.69,10.01 C 12.48,9.59 12.37,9.09 12.37,8.50 C 12.37,7.98 12.46,7.54 12.62,7.16 C 12.79,6.79 12.98,6.48 13.20,6.24 C 13.42,5.99 13.62,5.81 13.80,5.68 C 13.98,5.55 14.08,5.48 14.10,5.46 C 13.74,4.94 13.34,4.57 12.90,4.35 C 12.47,4.12 12.07,3.99 11.70,3.94 C 11.34,3.89 11.08,3.87 10.93,3.87 C 10.53,3.87 10.16,3.93 9.80,4.05 C 9.45,4.17 9.14,4.29 8.86,4.42 C 8.57,4.54 8.33,4.60 8.11,4.60 C 7.89,4.60 7.65,4.54 7.37,4.43 C 7.10,4.31 6.81,4.19 6.50,4.08 C 6.19,3.97 5.86,3.91 5.51,3.91 C 4.85,3.91 4.21,4.09 3.60,4.45 C 2.98,4.81 2.48,5.35 2.09,6.05 C 1.70,6.76 1.50,7.63 1.50,8.67 C 1.50,9.64 1.66,10.60 1.99,11.55 C 2.32,12.50 2.71,13.31 3.17,13.97 C 3.57,14.52 3.96,15.00 4.34,15.40 C 4.72,15.80 5.16,16.00 5.66,16.00 Z"/>
    </svg>
  '';

  barTrackSvg = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 12" width="520" height="12">
      <rect x="0.5" y="0.5" width="519" height="11" rx="5.5" ry="5.5" fill="#2c2c2e" stroke="#3a3a3c" stroke-width="1"/>
    </svg>
  '';

  barFillSvg = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 12" width="520" height="12">
      <rect x="0" y="0" width="520" height="12" rx="6" ry="6" fill="#ffffff"/>
    </svg>
  '';

  passwordBoxSvg = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 480 68" width="480" height="68">
      <rect x="1" y="1" width="478" height="66" rx="33" ry="33" fill="#242426" stroke="#48484a" stroke-width="2"/>
    </svg>
  '';

  bulletSvg = ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16" width="16" height="16">
      <circle cx="8" cy="8" r="6.5" fill="#ffffff"/>
    </svg>
  '';
in
runCommand "sequoia-plymouth"
  {
    nativeBuildInputs = [
      librsvg
      python3
    ];
    meta = {
      description = "Minimalist macOS Sequoia-style Plymouth boot splash theme";
      platforms = lib.platforms.linux;
    };
  }
  ''
    themeDir="$out/share/plymouth/themes/sequoia"
    mkdir -p "$themeDir"

    rsvg-convert -w 256 -h 256 -o "$themeDir/logo.png" <<'EOF'
    ${appleSvg}
    EOF
    rsvg-convert -w 520 -h 12 -o "$themeDir/bar-track.png" <<'EOF'
    ${barTrackSvg}
    EOF
    rsvg-convert -w 520 -h 12 -o "$themeDir/bar-fill.png" <<'EOF'
    ${barFillSvg}
    EOF
    rsvg-convert -w 480 -h 68 -o "$themeDir/password-box.png" <<'EOF'
    ${passwordBoxSvg}
    EOF
    rsvg-convert -w 16 -h 16 -o "$themeDir/bullet.png" <<'EOF'
    ${bulletSvg}
    EOF

    cp ${./sequoia.script} "$themeDir/sequoia.script"
    substitute ${./sequoia.plymouth} "$themeDir/sequoia.plymouth" \
      --replace-fail "@out@" "$out"

    # Validate Plymouth script syntax directly with Plymouth's own script.so parser.
    python3 - "$themeDir/sequoia.script" "${plymouth}/lib/plymouth/script.so" <<'PY'
    import ctypes, sys
    script_path, plugin_path = sys.argv[1], sys.argv[2]
    lib = ctypes.CDLL(plugin_path)
    lib.script_parse_file.argtypes = [ctypes.c_char_p]
    lib.script_parse_file.restype = ctypes.c_void_p
    ast = lib.script_parse_file(script_path.encode("utf-8"))
    if not ast:
        sys.exit(f"Plymouth script_parse_file failed for {script_path}")
    PY
  ''

{
  kdePackages,
  lib,
  sessionArtwork,
  stdenvNoCC,
}:

let
  themeName = "sequoia";
in
stdenvNoCC.mkDerivation {
  pname = "sequoia-sddm";
  inherit (kdePackages.plasma-desktop) version;
  src = "${kdePackages.plasma-desktop}/share/sddm/themes/breeze";

  patchFlags = [
    "-p1"
    "-F0"
  ];
  patches = [ ./layout.patch ];
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    theme="$out/share/sddm/themes/${themeName}"
    install -Dm644 Main.qml "$theme/Main.qml"
    for file in Login.qml KeyboardButton.qml SessionButton.qml VirtualKeyboard.qml QtVirtualKeyboard.qml; do
      install -m644 "$file" "$theme/$file"
    done
    cp -r faces "$theme/"
    install -m644 ${./metadata.desktop} "$theme/metadata.desktop"
    printf '[General]\nneedsFullUserModel=false\n' > "$theme/theme.conf"
    ln -s ${sessionArtwork} "$theme/session"
    runHook postInstall
  '';

  passthru = { inherit themeName; };

  meta = {
    description = "Sequoia SDDM theme based on Plasma Breeze login controls";
    homepage = "https://invent.kde.org/plasma/plasma-desktop";
    license = lib.licenses.lgpl2Plus;
    platforms = lib.platforms.linux;
  };
}

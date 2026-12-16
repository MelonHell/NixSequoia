{
  callPackage,
  kdePackages,
  lib,
  qt6,
  appearance ? import ../../appearance.nix { inherit lib; },
  replaceVars,
}:

let
  inherit (appearance.metrics) windowFrame;
  buttonAssets = callPackage ../window-buttons { inherit appearance; };
  decorationPatch = replaceVars ./sequoia-decoration.patch {
    titlebarPadding = toString windowFrame.titlebarPadding;
    titlebarButtonDiameter = toString windowFrame.titlebarButtonDiameter;
    titlebarButtonSize = toString windowFrame.titlebarButtonSize;
    titlebarButtonSpacing = toString windowFrame.titlebarButtonSpacing;
  };
  windowDecoration = {
    library = "org.melonhell.sequoia";
    theme = "Sequoia";
  };
in
kdePackages.breeze.overrideAttrs (old: {
  pname = "sequoia-decoration";
  outputs = [ "out" ];
  patchFlags = [
    "-p1"
    "-F0"
  ];
  patches = (old.patches or [ ]) ++ [ decorationPatch ];
  buildInputs = (old.buildInputs or [ ]) ++ [ qt6.qtsvg ];
  cmakeFlags =
    builtins.filter (flag: !(lib.hasPrefix "-DQt5" flag || lib.hasPrefix "-DKF5" flag)) old.cmakeFlags
    ++ [
      "-DBUILD_QT5=OFF"
      "-DBUILD_CURSOR=OFF"
      "-DBUILD_TESTING=OFF"
    ];
  postPatch = (old.postPatch or "") + ''
    install -Dm644 -t kdecoration/sequoia-assets ${buttonAssets}/kwin/*.svg
  '';
  buildPhase = ''
    runHook preBuild
    cmake --build . --target breezedecoration --parallel "$NIX_BUILD_CORES"
    runHook postBuild
  '';
  installPhase = ''
    runHook preInstall
    cmake --install . --component SequoiaDecoration
    runHook postInstall
  '';
  postInstall = "";
  dontWrapQtApps = true;
  passthru = (old.passthru or { }) // {
    inherit windowDecoration;
  };
  meta = builtins.removeAttrs old.meta [ "mainProgram" ] // {
    description = "Breeze window decoration with Sequoia titlebar buttons";
  };
})

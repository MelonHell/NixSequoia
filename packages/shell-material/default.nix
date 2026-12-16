{
  stdenv,
  cmake,
  qt6,
  kdePackages,
}:
stdenv.mkDerivation {
  pname = "sequoia-shell-material";
  version = "1";
  src = ./.;
  nativeBuildInputs = [ cmake ];
  buildInputs = [
    qt6.qtdeclarative
    kdePackages.kwindowsystem
  ];
  dontWrapQtApps = true;
}

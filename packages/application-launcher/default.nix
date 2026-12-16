{
  stdenv,
  cmake,
  qt6,
  kdePackages,
  dolphin,
}:
stdenv.mkDerivation {
  pname = "sequoia-shell-application-launcher";
  version = "1";
  src = ./.;
  nativeBuildInputs = [ cmake ];
  buildInputs = [
    qt6.qtdeclarative
    kdePackages.kio
    kdePackages.kservice
  ];
  cmakeFlags = [
    "-DKTRASH6_PATH=${kdePackages.kio}/bin/ktrash6"
    "-DKIOCLIENT_PATH=${kdePackages.kde-cli-tools}/bin/kioclient"
    "-DKCMSHELL6_PATH=${kdePackages.kcmutils}/bin/kcmshell6"
    "-DDOLPHIN_PATH=${dolphin}/bin/dolphin"
  ];
  dontWrapQtApps = true;
}

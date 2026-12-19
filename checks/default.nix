{
  pkgs,
  shellConfig,
  plasmaDesktop,
  sequoiaTheme,
  sequoiaSddm,
  sequoiaGreeter,
}:

let
  qt = pkgs.qt6;
  # What the lock screen, SDDM and the splash can import: the same Qt and KDE modules as the session.
  sessionImports = pkgs.lib.makeSearchPath "lib/qt-6/qml" [
    qt.qtdeclarative
    qt.qtshadertools
    pkgs.kdePackages.plasma-workspace
    pkgs.kdePackages.plasma-nm
    pkgs.kdePackages.ki18n
    pkgs.kdePackages.kirigami.unwrapped
  ];
  # What the lock screen and SDDM roots import beyond that: Breeze components, kscreenlocker and the rest of the Plasma stack.
  rootImports = pkgs.lib.makeSearchPath "lib/qt-6/qml" (
    [
      qt.qtdeclarative
      qt.qtshadertools
      qt.qt5compat
      qt.qtvirtualkeyboard
      pkgs.kdePackages.kirigami.unwrapped
    ]
    ++ (with pkgs.kdePackages; [
      plasma-workspace
      plasma-nm
      ki18n
      breeze
      kscreenlocker
      ksvg
      kcmutils
      kcoreaddons
      libplasma
      plasma-desktop
      kconfig
      kservice
      kdeclarative
      kitemmodels
      kquickcharts
      kwindowsystem
      kirigami-addons
    ])
  );
  qmlcachegen = "${qt.qtdeclarative}/libexec/qmlcachegen";
  # Syntax and bytecode only: these files import KDE modules that the build sandbox lacks.
  compile = directory: ''
    sources=$(find -L ${directory} -name '*.qml' -type f)
    test -n "$sources" || { echo "no QML under ${directory}"; exit 1; }
    for source in $sources; do
      ${qmlcachegen} --only-bytecode --resource-path "/$(basename "$source")" -o "$TMPDIR/test.qmlc" "$source"
    done
  '';
in
{
  quickshell = pkgs.runCommand "check-quickshell" { } ''
    cd ${shellConfig}
    ${pkgs.python3}/bin/python3 ${./check-kit-core.py} design
    ${pkgs.python3}/bin/python3 ${./check-shell-resources.py} . ${./shell-ratchet.json}
    ${pkgs.nodejs-slim}/bin/node ${./check-capture-graph.mjs} "$PWD/services/CaptureGraph.mjs" ${./fixtures/capture-graph.json}
    ${pkgs.nodejs-slim}/bin/node ${./check-settings-migration.mjs} "$PWD/settings/SettingsMigration.mjs" ${./fixtures/settings-migration.json}
    shopt -s globstar
    for source in **/*.qml; do
      ${qmlcachegen} --only-bytecode \
        --resource-path "/$source" -o "$TMPDIR/test.qmlc" "$source"
    done
    touch "$out"
  '';

  # A patch can still apply after a Plasma update and leave a file that no longer compiles.
  plasma-qml = pkgs.runCommand "check-plasma-qml" { nativeBuildInputs = [ pkgs.findutils ]; } ''
    ${compile "${plasmaDesktop}/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen"}
    ${compile "${sequoiaSddm}/share/sddm/themes/sequoia"}
    ${compile "${sequoiaGreeter}/share/sequoia-greeter"}
    ${compile "${sequoiaTheme}/share/plasma/look-and-feel"}
    ${compile "${sequoiaTheme}/share/kwin/tabbox"}
    touch "$out"
  '';

  # The session installs the kit core next to its own QML. A core that does not load leaves the lock screen
  # without a password field, so every installed file is created offscreen with the session's import paths.
  # A binding that reads a missing field only logs a TypeError and still gives an object, so those lines fail too.
  session-qml = pkgs.runCommand "check-session-qml" { } ''
    export HOME="$TMPDIR" XDG_RUNTIME_DIR="$TMPDIR" QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1
    export QML_IMPORT_PATH=${sessionImports} QT_PLUGIN_PATH=${qt.qtbase}/lib/qt-6/plugins
    timeout 120 ${qt.qtdeclarative}/bin/qml ${./load-qml.qml} -- ${sequoiaTheme.sessionArtwork}/*.qml > "$TMPDIR/log" 2>&1 \
      || { cat "$TMPDIR/log"; exit 1; }
    cat "$TMPDIR/log"
    if grep -E 'TypeError|ReferenceError|is not a function|Unable to assign' "$TMPDIR/log"; then exit 1; fi
    touch "$out"
  '';

  # The lock screen and SDDM roots load with the real Plasma modules and the installed kit. Their context
  # (authenticator, sddm, userModel) belongs to the greeter, so bindings that read it log errors here by design;
  # session-roots-context.txt lists those. Any other TypeError or ReferenceError fails the check.
  # LockScreenUi is left out: ScreenLocker.ActiveScreenMonitor is registered by kscreenlocker_greet itself.
  session-roots = pkgs.runCommand "check-session-roots" { } ''
    export HOME="$TMPDIR" XDG_RUNTIME_DIR="$TMPDIR" QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1
    export QML_IMPORT_PATH=${rootImports} QT_PLUGIN_PATH=${qt.qtbase}/lib/qt-6/plugins
    cp -r --no-preserve=mode ${plasmaDesktop}/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen lock
    cp -r --no-preserve=mode ${sequoiaSddm}/share/sddm/themes/sequoia sddm
    rm -f lock/session sddm/session
    ln -s ${sequoiaTheme.sessionArtwork} lock/session
    ln -s ${sequoiaTheme.sessionArtwork} sddm/session
    timeout 120 ${qt.qtdeclarative}/bin/qml ${./load-qml.qml} -- "$PWD/lock/MainBlock.qml" "$PWD/sddm/Main.qml" > "$TMPDIR/log" 2>&1 \
      || { cat "$TMPDIR/log"; exit 1; }
    cat "$TMPDIR/log"
    export LC_ALL=C
    # Line numbers are dropped so that a Plasma update does not shift the list.
    grep -E 'TypeError|ReferenceError|is not a function' "$TMPDIR/log" | sed -E 's#^[a-z]+:/+([^ ]*/)?([^/ ]+):[0-9]+:#\2:#' | sort -u > "$TMPDIR/errors"
    if comm -13 ${./fixtures/session-roots-context.txt} "$TMPDIR/errors" | grep .; then exit 1; fi
    touch "$out"
  '';

  # Imports, unqualified access and unresolved types fail; the rest of qmllint's findings are only listed.
  # Run from another directory: next to a qmldir, qmllint reports every singleton as undeclared.
  # The Quickshell part of qs.* cannot be linted here: qs.services imports KDE modules the sandbox lacks.
  qml-lint = pkgs.runCommand "check-qml-lint" { } ''
    cd "$TMPDIR"
    ${qt.qtdeclarative}/bin/qmllint --ignore-settings -I ${
      pkgs.lib.replaceStrings [ ":" ] [ " -I " ] sessionImports
    } \
      --import error --unqualified error --unresolved-type error \
      ${sequoiaTheme.sessionArtwork}/*.qml
    touch "$out"
  '';

  # plasmashell has no Quickshell, so the desktop menu fails to load if it reaches shell-only types.
  plasmashell-imports = pkgs.runCommand "check-plasmashell-imports" { } ''
    ${pkgs.python3}/bin/python3 ${./check-plasmashell-imports.py} ${shellConfig} modules/desktop/PlasmaMenu.qml
    touch "$out"
  '';
}

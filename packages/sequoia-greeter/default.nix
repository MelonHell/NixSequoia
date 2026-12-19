{
  coreutils,
  dbus,
  jq,
  kdePackages,
  lib,
  makeBinaryWrapper,
  quickshell,
  qt6,
  runCommand,
  sessionArtwork,
  systemd,
  writeShellApplication,
  cursorTheme ? "macOS",
  cursorSize ? 24,
  xkbLayout ? "us",
  xkbOptions ? "",
  xkbVariant ? "",
}:

let
  qmlImportPath = lib.makeSearchPath "lib/qt-6/qml" ([
    quickshell
    qt6.qtdeclarative
    qt6.qtshadertools
    qt6.qt5compat
    kdePackages.kirigami.unwrapped
    kdePackages.plasma-workspace
    kdePackages.plasma-nm
    kdePackages.ki18n
    kdePackages.kcoreaddons
    kdePackages.kconfig
    kdePackages.ksvg
    kdePackages.libplasma
    kdePackages.kwindowsystem
  ]);

  greeterTree = runCommand "sequoia-greeter-qml" { } ''
    install -Dm644 ${./shell.qml} "$out/shell.qml"
    ln -s ${sessionArtwork} "$out/session"
  '';

  greeterQs = runCommand "sequoia-greeter-qs" { nativeBuildInputs = [ makeBinaryWrapper ]; } ''
    makeWrapper ${quickshell}/bin/qs "$out/bin/qs" \
      --prefix QML2_IMPORT_PATH : ${qmlImportPath} \
      --suffix PATH : ${
        lib.makeBinPath [
          coreutils
          systemd
        ]
      }
  '';

  sessionScript = writeShellApplication {
    name = "sequoia-greeter-session";
    runtimeInputs = [
      coreutils
      dbus
      jq
      kdePackages.kwin
      systemd
    ];
    text = ''
      exec > >(systemd-cat -t sequoia-greeter) 2>&1
      runtime_dir="''${XDG_RUNTIME_DIR:-/tmp/sequoia-greeter-$UID}"
      mkdir -p "$runtime_dir/sequoia-greeter-config" "$runtime_dir/sequoia-greeter-cache" "$runtime_dir/sequoia-greeter-home"
      export HOME="$runtime_dir/sequoia-greeter-home"
      export XDG_CONFIG_HOME="$runtime_dir/sequoia-greeter-config"
      export XDG_CACHE_HOME="$runtime_dir/sequoia-greeter-cache"
      export XCURSOR_THEME=${lib.escapeShellArg cursorTheme}
      export XCURSOR_SIZE=${lib.escapeShellArg (toString cursorSize)}
      export QT_QPA_PLATFORM=wayland
      export QSG_RENDER_LOOP=basic
      export QS_DISABLE_CRASH_HANDLER=1
      export QS_DISABLE_FILE_WATCHER=1
      export XDG_SESSION_TYPE=wayland

      base_cfg="''${SEQUOIA_GREETER_CONFIG:-/etc/sequoia/greeter.json}"
      runtime_cfg="$runtime_dir/sequoia-greeter-config/greeter.json"
      if [ -r "$base_cfg" ]; then
        # Populate avatar paths dynamically from AccountsService or SDDM faces if readable.
        jq -c '.users |= map(. + {avatar: ""})' "$base_cfg" > "$runtime_cfg.tmp" || cp "$base_cfg" "$runtime_cfg.tmp"
        while IFS= read -r uname; do
          [ -n "$uname" ] || continue
          for candidate in \
            "/var/lib/AccountsService/icons/$uname" \
            "/run/current-system/sw/share/sddm/faces/$uname.face.icon" \
            "/home/$uname/.face.icon"; do
            if [ -r "$candidate" ]; then
              jq --arg u "$uname" --arg a "$candidate" \
                '.users |= map(if .name == $u then .avatar = $a else . end)' \
                "$runtime_cfg.tmp" > "$runtime_cfg.next" && mv "$runtime_cfg.next" "$runtime_cfg.tmp"
              break
            fi
          done
        done < <(jq -r '.users[].name // empty' "$runtime_cfg.tmp")
        mv "$runtime_cfg.tmp" "$runtime_cfg"
        export SEQUOIA_GREETER_CONFIG="$runtime_cfg"
      else
        export SEQUOIA_GREETER_CONFIG="$base_cfg"
      fi

      cat > "$XDG_CONFIG_HOME/kcminputrc" <<'EOF'
      [Keyboard]
      NumLock=0

      [Mouse]
      cursorTheme=${cursorTheme}
      cursorSize=${toString cursorSize}
      EOF

      cat > "$XDG_CONFIG_HOME/kxkbrc" <<'EOF'
      [Layout]
      LayoutList=${xkbLayout}
      Options=${xkbOptions}
      VariantList=${xkbVariant}
      Use=true
      EOF

      exec dbus-run-session -- kwin_wayland \
        --no-global-shortcuts \
        --no-kactivities \
        --no-lockscreen \
        --locale1 \
        --exit-with-session "${greeterQs}/bin/qs -p ${greeterTree}"
    '';
  };
in
runCommand "sequoia-greeter"
  {
    passthru = {
      inherit greeterTree greeterQs;
    };
  }
  ''
    mkdir -p "$out/bin" "$out/share/sequoia-greeter"
    ln -s ${sessionScript}/bin/sequoia-greeter-session "$out/bin/sequoia-greeter-session"
    ln -s ${greeterTree}/* "$out/share/sequoia-greeter/"
  ''

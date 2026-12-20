{
  inputs,
  pkgs,
}:

let
  username = "greeteruser";
  password = "secret";
in
pkgs.testers.runNixOSTest {
  name = "sequoia-greeter-integration";
  node.pkgsReadOnly = false;

  nodes.machine =
    { lib, pkgs, ... }:
    {
      imports = [
        inputs.self.nixosModules.sequoia
        inputs.home-manager.nixosModules.home-manager
      ];

      nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "apple_cursor";

      virtualisation.memorySize = 3072;
      virtualisation.cores = 4;

      sequoia.greeter = "greetd";
      sequoia.plymouth.enable = false;
      services.displayManager.autoLogin.enable = false;

      users.users.${username} = {
        isNormalUser = true;
        uid = 1000;
        description = "Greeter Test";
        initialPassword = password;
      };

      home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users.${username} = {
          home.stateVersion = "26.05";
          xdg.userDirs = {
            enable = true;
            createDirectories = true;
          };
        };
      };
    };

  testScript = ''
    from datetime import timedelta

    try:
        machine.start()
        machine.wait_for_unit("greetd.service")

        # Wait until Quickshell greeter is running and loaded cleanly inside kwin_wayland.
        machine.wait_until_succeeds(
            "pgrep -u greeter -f 'quickshell.*sequoia-greeter-qml'",
            timeout=timedelta(seconds=60),
        )
        machine.wait_until_succeeds(
            "journalctl -b -t sequoia-greeter -o cat | grep -q 'Configuration Loaded'",
            timeout=timedelta(seconds=60),
        )

        # Ensure zero QML load/runtime errors in the greeter.
        machine.succeed(
            "journalctl -b -t sequoia-greeter -o cat > /tmp/greeter-journal",
            "! grep -Ei 'Failed to load|is not installed|is not a type|TypeError|ReferenceError' /tmp/greeter-journal",
        )

        # Wait for the first frame and keyboard focus to settle on the password field, then type password and submit.
        machine.sleep(5)
        machine.send_chars("${password}\n")

        # Verify greetd authenticated the user and started a real Plasma Wayland + sequoia-shell session!
        machine.wait_until_succeeds(
            "for s in $(loginctl show-user ${username} -p Sessions --value 2>/dev/null); do "
            "test \"$(loginctl show-session \"$s\" -p Type --value)\" = wayland && exit 0; done; exit 1",
            timeout=timedelta(seconds=90),
        )
        machine.wait_until_succeeds(
            "pgrep -u ${username} -f 'quickshell.*sequoia-shell'",
            timeout=timedelta(seconds=90),
        )
        # Verify native Polkit agent is up and legacy plasmashell + plasma-polkit-agent stay disabled.
        machine.wait_until_succeeds(
            "pgrep -u ${username} -f 'polkit-agent.py'",
            timeout=timedelta(seconds=30),
        )
        machine.succeed(
            "test \"$(cat /var/cache/sequoia-greeter/last-user)\" = '${username}'",
            "! pgrep -u ${username} -x plasmashell",
            "! pgrep -u ${username} -f polkit-kde-authentication-agent-1",
        )
    except Exception:
        _, report = machine.execute(
            "journalctl -b -n 200 --no-pager _SYSTEMD_UNIT=greetd.service + SYSLOG_IDENTIFIER=sequoia-greeter",
            timeout=timedelta(seconds=15),
        )
        print("=== GREETD + GREETER JOURNAL ===")
        print(report)
        raise
  '';
}

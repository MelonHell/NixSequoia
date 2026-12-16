import json
import shlex
from datetime import timedelta

home = "/home/smoke"
config_json = f"{home}/.config/sequoia-shell/config.json"
dock_json = f"{home}/.local/state/sequoia-shell/dock.json"
# The fixture's dock.ini holds these two in this order, not the shell's default order.
initial = ["applications:org.kde.konsole.desktop", "applications:org.kde.dolphin.desktop"]
kate = "applications:org.kde.kate.desktop"
reordered = [kate, *initial]
user = (
    "runuser -u smoke -- env XDG_RUNTIME_DIR=/run/user/1000 "
    "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
)
service_pid = f"{user} systemctl --user show sequoia-shell --property=MainPID --value"


def ipc(*args):
    client = (
        "env WAYLAND_DISPLAY=wayland-sequoia-smoke "
        "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/sequoia-smoke/bus"
    )
    return (
        f"pid=$({service_pid}) && test \"$pid\" -gt 0 && "
        f"{user} {client} timeout 20 qs ipc --pid \"$pid\" call smoke {shlex.join(args)}"
    )


def check_shell(launchers):
    selector = shlex.quote(".docks == [$order, $order] and (.screens | unique | length) == 2 "
                           "and .bars == 2 and (.folders | length) >= 2")
    order = shlex.quote(json.dumps(launchers))
    try:
        machine.wait_until_succeeds(
            f"{ipc('ready')} | grep -qx ready", timeout=timedelta(minutes=3)
        )
        machine.wait_until_succeeds(
            f"{ipc('state')} | jq -e --argjson order {order} {selector}", timeout=timedelta(seconds=30)
        )
    except Exception:
        print(machine.execute(ipc("state"), timeout=timedelta(seconds=15))[1])
        raise


def check_stored(launchers):
    machine.succeed(
        f"jq -e --argjson order {shlex.quote(json.dumps(launchers))} '.launchers == $order' {dock_json}",
        f"jq -e '.iconSize == 64 and .stackView == \"grid\" and .language == \"en\"' {config_json}",
    )


def kill_shell():
    previous_pid = machine.succeed(service_pid).strip()
    assert previous_pid.isdigit() and int(previous_pid) > 0
    machine.succeed(f"{user} systemctl --user kill --signal=KILL --kill-whom=main sequoia-shell")
    machine.wait_until_succeeds(
        f"pid=$({service_pid}) && test \"$pid\" -gt 0 && test \"$pid\" != {previous_pid}",
        timeout=timedelta(seconds=30),
    )


def wayland_session():
    return (
        "for session in $(loginctl show-user smoke -p Sessions --value 2>/dev/null); do "
        "if test \"$(loginctl show-session \"$session\" -p Type --value)\" = wayland; "
        "then echo \"$session\"; exit 0; fi; done; exit 1"
    )


try:
    with subtest("First Plasma Wayland login and legacy settings migration"):
        machine.start()
        machine.wait_for_unit("home-manager-smoke.service")
        machine.wait_for_unit("display-manager.service")
        machine.wait_until_succeeds(wayland_session(), timeout=timedelta(seconds=90))
        first_session = machine.succeed(wayland_session()).strip()
        check_shell(initial)
        check_stored(initial)

    with subtest("Spotlight runner, pin, reorder and restart shell on two outputs"):
        machine.succeed(
            f"{user} sh -c 'printf \"[Basic Settings]\\nIndexing-Enabled=false\\n\" > {home}/.config/baloofilerc'"
        )
        machine.succeed(ipc("search", "лфеу"))
        machine.wait_until_succeeds(
            f"{ipc('state')} | jq -e '.spotlight and .fileIndexingDisabled and .selected == \"application:org.kde.kate\"'",
            timeout=timedelta(seconds=30),
        )
        machine.succeed(ipc("search", "2+2"))
        machine.wait_until_succeeds(
            f"{ipc('state')} | jq -e '.spotlight and .calculation'", timeout=timedelta(seconds=30)
        )
        machine.succeed(ipc("pin", "org.kde.kate"))
        check_shell([*initial, kate])
        check_stored([*initial, kate])
        machine.succeed(ipc("move", "2", "0"))
        check_shell(reordered)
        check_stored(reordered)
        machine.succeed(f"{user} systemctl --user restart sequoia-shell")
        check_shell(reordered)
        check_stored(reordered)
        kill_shell()
        check_shell(reordered)
        check_stored(reordered)

    with subtest("Second login preserves shell layout and settings"):
        machine.succeed(
            "systemctl stop display-manager.service",
            "if loginctl show-user smoke >/dev/null 2>&1; then loginctl terminate-user smoke; fi",
        )
        machine.wait_until_succeeds(
            "! systemctl is-active --quiet user@1000.service && test ! -S /run/user/1000/bus",
            timeout=timedelta(seconds=45),
        )
        machine.succeed("systemctl start display-manager.service")
        machine.wait_until_succeeds(
            f"session=$({wayland_session()}) && test \"$session\" != {shlex.quote(first_session)}",
            timeout=timedelta(seconds=90),
        )
        assert machine.succeed(wayland_session()).strip() != first_session
        check_shell(reordered)
        check_stored(reordered)

    with subtest("An intentionally empty dock survives restart on both outputs"):
        for launcher in reordered:
            machine.succeed(ipc("unpin", launcher.removeprefix("applications:").removesuffix(".desktop")))
        check_shell([])
        check_stored([])
        kill_shell()
        check_shell([])
        check_stored([])
        machine.succeed(
            f"{user} systemctl --user stop sequoia-shell",
            f"{user} systemctl --user start sequoia-shell",
        )
        check_shell([])

    with subtest("First start without settings files and a broken settings file"):
        defaults = ["applications:org.kde.dolphin.desktop", "applications:org.kde.konsole.desktop"]
        machine.succeed(
            f"{user} systemctl --user stop sequoia-shell",
            f"{user} rm -f {config_json} {dock_json} {home}/.config/quickshell/new-ui/shell.ini "
            f"{home}/.config/quickshell/new-ui/dock.ini",
            f"{user} systemctl --user start sequoia-shell",
        )
        check_shell(defaults)
        machine.succeed(
            f"jq -e --argjson order {shlex.quote(json.dumps(defaults))} '.launchers == $order' {dock_json}",
            f"jq -e '.iconSize == 48 and .language == \"ru\"' {config_json}",
        )
        machine.succeed(
            f"{user} systemctl --user stop sequoia-shell",
            f"printf '{{\"launchers\": [' | {user} tee {dock_json} > /dev/null",
            f"{user} systemctl --user start sequoia-shell",
        )
        check_shell(defaults)
        machine.succeed(f"test \"$(cat {dock_json}.broken)\" = '{{\"launchers\": ['")

    machine.succeed(
        "journalctl -b _SYSTEMD_USER_UNIT=sequoia-shell.service -o cat > /tmp/shell-journal",
        "test -s /tmp/shell-journal",
        "! grep -Ei 'failed to load|is not installed|is not a type|TypeError|ReferenceError' /tmp/shell-journal",
    )
except Exception:
    _, report = machine.execute(
        "journalctl -b -n 200 --no-pager "
        "_SYSTEMD_UNIT=home-manager-smoke.service + _SYSTEMD_UNIT=display-manager.service "
        "+ _SYSTEMD_UNIT=sequoia-test-fixtures.service "
        "+ _SYSTEMD_USER_UNIT=sequoia-shell.service + _SYSTEMD_USER_UNIT=plasma-kwin_wayland.service "
        "+ _SYSTEMD_USER_UNIT=plasma-plasmashell.service "
        "+ _SYSTEMD_USER_UNIT=sequoia-smoke-compositor.service "
        "+ _SYSTEMD_USER_UNIT=sequoia-smoke-bus.service",
        timeout=timedelta(seconds=15),
    )
    print(report)
    raise

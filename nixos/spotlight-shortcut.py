import asyncio
import os
import sys
from pathlib import Path

from dbus_next import DBusError
from dbus_next.aio import MessageBus

# The session may still be starting: plasmashell registers its launcher action late.
# One limit covers the wait and every D-Bus call; on timeout the unit fails and systemd retries it.
TIMEOUT = 60
LAUNCHER_ACTION = "activate application launcher"


async def wait_for_launcher(bus, shortcuts):
    # The default Meta binding comes with the launcher action: moving Meta earlier would let it claim Meta again.
    service = "org.kde.kglobalaccel"
    while True:
        try:
            component_path = await shortcuts.call_get_component("plasmashell")
            component = bus.get_proxy_object(service, component_path, await bus.introspect(service, component_path))
            if LAUNCHER_ACTION in await component.get_interface("org.kde.kglobalaccel.Component").call_shortcut_names():
                return
        except DBusError:
            pass
        await asyncio.sleep(1)


async def configure(desktop_id, wait_for_plasma=True):
    bus = await MessageBus().connect()
    try:
        service = "org.kde.kglobalaccel"
        path = "/kglobalaccel"
        while True:
            try:
                proxy = bus.get_proxy_object(service, path, await bus.introspect(service, path))
                break
            except DBusError:
                await asyncio.sleep(1)
        shortcuts = proxy.get_interface("org.kde.KGlobalAccel")
        if wait_for_plasma:
            await wait_for_launcher(bus, shortcuts)

        spotlight = [desktop_id, "_launch", "", ""]
        plasma_launcher = ["plasmashell", LAUNCHER_ACTION, "", ""]
        # QKeySequence is a D-Bus struct containing an array of four Qt key codes.
        bare_meta = [[0x01000022, 0, 0, 0]]

        owner = (await shortcuts.call_action_list(bare_meta))[:2]
        if owner == spotlight[:2]:
            return
        if owner and owner != plasma_launcher[:2]:
            print(f"Meta is assigned to {owner[0]}; leaving that shortcut in place")
            return

        configured = await shortcuts.call_shortcut_keys(spotlight)
        if configured and bare_meta not in configured:
            return

        config_home = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
        config = config_home / "kglobalshortcutsrc"
        if config.exists():
            section = ""
            for raw_line in config.read_text(encoding="utf-8", errors="replace").splitlines():
                line = raw_line.strip()
                if line.startswith("["):
                    section = line.removesuffix("[$i]")
                elif section in (f"[{desktop_id}]", f"[services][{desktop_id}]") and "=" in line:
                    key, value = line.split("=", 1)
                    if key.strip() == "_launch":
                        # A profile can explicitly clear a shortcut, producing no active keys.
                        if value.strip().partition(",")[0].strip() in ("", "none"):
                            return

        if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
            # The Shortcuts KCM uses an empty action to load a newly installed desktop file.
            await shortcuts.call_do_register([desktop_id, "", "", ""])
            await shortcuts.call_unregister(desktop_id, "")
            if bare_meta not in await shortcuts.call_default_shortcut_keys(spotlight):
                raise RuntimeError("KDE could not load the Spotlight shortcut")

        spotlight_keys = await shortcuts.call_shortcut_keys(spotlight)
        try:
            plasma_keys = await shortcuts.call_shortcut_keys(plasma_launcher)
        except DBusError:
            plasma_keys = []
        remaining_keys = [key for key in plasma_keys if key != bare_meta]
        try:
            if remaining_keys != plasma_keys:
                await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, remaining_keys)
            if bare_meta not in spotlight_keys:
                await shortcuts.call_set_foreign_shortcut_keys(spotlight, [*spotlight_keys, bare_meta])
            if (await shortcuts.call_action_list(bare_meta))[:2] != spotlight[:2]:
                raise RuntimeError("KDE did not route Meta to Spotlight")
        except (Exception, asyncio.CancelledError):
            try:
                async with asyncio.timeout(2):
                    await shortcuts.call_set_foreign_shortcut_keys(spotlight, spotlight_keys)
            finally:
                if remaining_keys != plasma_keys:
                    async with asyncio.timeout(2):
                        await shortcuts.call_set_foreign_shortcut_keys(plasma_launcher, plasma_keys)
            raise
    finally:
        if bus.connected:
            bus.disconnect()


async def main():
    state_home = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    # The marker keeps its old path so that an upgrade does not repeat the setup.
    marker = state_home / "quickshell/new-ui/spotlight-shortcut-v1"
    # The marker is set only after the shortcut is routed; a start before plasmashell is ready repeats.
    if marker.exists():
        return
    args = [arg for arg in sys.argv[1:] if arg != "--no-plasmashell"]
    wait_for_plasma = "--no-plasmashell" not in sys.argv[1:]
    async with asyncio.timeout(TIMEOUT):
        await configure(args[0], wait_for_plasma=wait_for_plasma)
    marker.parent.mkdir(parents=True, exist_ok=True)
    marker.touch()


if __name__ == "__main__":
    asyncio.run(main())

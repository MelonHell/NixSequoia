"""Watch and control KWin Night Light, UPower PowerProfiles, and keyboard backlight."""

import asyncio
import json
import os
from pathlib import Path
import sys
import tempfile

from dbus_next import BusType, DBusError, ErrorType, Message, MessageFlag, MessageType, NameFlag, Variant
from dbus_next.aio import MessageBus

from bus_commands import run_commands

DBUS = "org.freedesktop.DBus"
PROPS = DBUS + ".Properties"
PLASMASHELL = "org.kde.plasmashell"
OSD_PATH = "/org/kde/osdService"
OSD_IFACE = "org.kde.osdService"

KWIN = "org.kde.KWin"
NIGHT_LIGHT_PATH = "/org/kde/KWin/NightLight"
NIGHT_LIGHT_IFACE = "org.kde.KWin.NightLight"

POWER_SERVICES = (
    ("org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles"),
    ("net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles"),
)

UPOWER = "org.freedesktop.UPower"
KBD_PATH = "/org/freedesktop/UPower/KbdBacklight"
KBD_IFACE = "org.freedesktop.UPower.KbdBacklight"


def kwinrc_path():
    config_home = os.environ.get("XDG_CONFIG_HOME") or os.path.join(os.path.expanduser("~"), ".config")
    return Path(config_home) / "kwinrc"


def read_night_color_config():
    path = kwinrc_path()
    result = {"active": False, "temperature": 4500}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError:
        return result
    in_section = False
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            in_section = stripped == "[NightColor]"
            continue
        if not in_section or "=" not in stripped or stripped.startswith("#"):
            continue
        key, _, value = stripped.partition("=")
        key = key.strip()
        value = value.strip()
        if key == "Active":
            result["active"] = value.lower() == "true"
        elif key == "NightTemperature":
            try:
                result["temperature"] = max(1700, min(6500, int(value)))
            except ValueError:
                pass
    return result


def write_night_color_config(updates):
    path = kwinrc_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    try:
        raw = path.read_text(encoding="utf-8")
        lines = raw.splitlines()
    except OSError:
        lines = []

    pending = dict(updates)
    out = []
    in_section = False
    section_found = False

    def flush_pending():
        for key, value in list(pending.items()):
            out.append(f"{key}={value}")
        pending.clear()

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if in_section:
                flush_pending()
            in_section = stripped == "[NightColor]"
            if in_section:
                section_found = True
            out.append(line)
            continue
        if in_section and "=" in stripped and not stripped.startswith("#"):
            key, _, _ = stripped.partition("=")
            key = key.strip()
            if key in pending:
                out.append(f"{key}={pending.pop(key)}")
                continue
        out.append(line)

    if in_section:
        flush_pending()
    elif not section_found and pending:
        if out and out[-1] != "":
            out.append("")
        out.append("[NightColor]")
        flush_pending()

    content = "\n".join(out) + ("\n" if out else "")
    fd, tmp = tempfile.mkstemp(prefix=".kwinrc.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


async def get_all_props(bus, dest, path, iface):
    try:
        reply = await bus.call(Message(
            destination=dest, path=path, interface=PROPS,
            member="GetAll", signature="s", body=[iface],
        ))
    except (DBusError, ValueError, OSError):
        return None
    if reply.message_type == MessageType.ERROR or not reply.body:
        return None
    return {key: val.value for key, val in reply.body[0].items()}


async def query_night_light(session_bus):
    cfg = read_night_color_config()
    props = await get_all_props(session_bus, KWIN, NIGHT_LIGHT_PATH, NIGHT_LIGHT_IFACE) if session_bus else None
    if not props or not props.get("available", False):
        return {
            "available": False,
            "enabled": False,
            "running": False,
            "currentTemperature": 6500,
            "targetTemperature": cfg["temperature"],
            "configuredTemperature": cfg["temperature"],
        }
    return {
        "available": True,
        "enabled": bool(props.get("enabled", False)),
        "running": bool(props.get("running", False)),
        "currentTemperature": int(props.get("currentTemperature", 6500)),
        "targetTemperature": int(props.get("targetTemperature", cfg["temperature"])),
        "configuredTemperature": cfg["temperature"],
    }


async def find_power_profiles_service(system_bus):
    if not system_bus:
        return None, None
    for dest, path, iface in POWER_SERVICES:
        props = await get_all_props(system_bus, dest, path, iface)
        if props is not None:
            return (dest, path, iface), props
    return None, None


async def query_power_profiles(system_bus):
    target, props = await find_power_profiles_service(system_bus)
    if not target or not props:
        return {"available": False, "active": "", "profiles": []}, None
    profiles = []
    for entry in props.get("Profiles", []):
        if isinstance(entry, dict) and "Profile" in entry:
            val = entry["Profile"]
            name = val.value if isinstance(val, Variant) else val
            if isinstance(name, str) and name:
                profiles.append(name)
    return {
        "available": len(profiles) > 0,
        "active": str(props.get("ActiveProfile", "")),
        "profiles": profiles,
    }, target


async def query_kbd_backlight(system_bus):
    if not system_bus:
        return {"available": False, "brightness": 0, "maxBrightness": 0}
    try:
        max_reply = await system_bus.call(Message(
            destination=UPOWER, path=KBD_PATH, interface=KBD_IFACE, member="GetMaxBrightness",
        ))
        if max_reply.message_type == MessageType.ERROR or not max_reply.body:
            return {"available": False, "brightness": 0, "maxBrightness": 0}
        max_val = int(max_reply.body[0])
        if max_val <= 0:
            return {"available": False, "brightness": 0, "maxBrightness": 0}
        cur_reply = await system_bus.call(Message(
            destination=UPOWER, path=KBD_PATH, interface=KBD_IFACE, member="GetBrightness",
        ))
        if cur_reply.message_type == MessageType.ERROR or not cur_reply.body:
            return {"available": False, "brightness": 0, "maxBrightness": 0}
        return {
            "available": True,
            "brightness": max(0, min(max_val, int(cur_reply.body[0]))),
            "maxBrightness": max_val,
        }
    except (DBusError, ValueError, OSError):
        return {"available": False, "brightness": 0, "maxBrightness": 0}


async def add_match(bus, rule):
    try:
        await bus.call(Message(
            destination=DBUS, path="/org/freedesktop/DBus", interface=DBUS,
            member="AddMatch", signature="s", body=[rule],
        ))
    except (DBusError, OSError):
        pass


async def main():
    session_bus = await MessageBus(bus_type=BusType.SESSION).connect()
    try:
        system_bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
    except Exception:
        system_bus = None

    refresh = asyncio.Event()
    power_target = None
    last_sent = None

    def publish(state):
        nonlocal last_sent
        if state == last_sent:
            return
        last_sent = state
        try:
            print(json.dumps(state), flush=True)
        except BrokenPipeError:
            pass

    def emit_osd(kind, percent):
        try:
            clamped = max(0, min(100, int(percent)))
            print(json.dumps({"osd": {"kind": kind, "percent": clamped}}), flush=True)
        except (BrokenPipeError, ValueError, TypeError):
            pass

    def on_session_signal(message):
        if message.message_type == MessageType.METHOD_CALL:
            if message.path == OSD_PATH and message.interface == OSD_IFACE:
                member = message.member
                if member in ("brightnessChanged", "screenBrightnessChanged") and message.body:
                    emit_osd("brightness", message.body[0])
                elif member == "keyboardBrightnessChanged" and message.body:
                    emit_osd("kbdBrightness", message.body[0])
                if message.flags & MessageFlag.NO_REPLY_EXPECTED:
                    return True
                return Message.new_method_return(message)
            if message.interface in ("org.freedesktop.DBus.Peer", "org.freedesktop.DBus.Introspectable"):
                return None
            # KDE services probe /MainApplication and other org.kde.plasmashell paths.
            # Return a clean D-Bus error instead of letting dbus-next log a traceback.
            if message.flags & MessageFlag.NO_REPLY_EXPECTED:
                return True
            if message.path == OSD_PATH:
                return Message.new_error(
                    message, ErrorType.UNKNOWN_INTERFACE, f"No interface {message.interface} at {message.path}"
                )
            return Message.new_error(
                message, ErrorType.UNKNOWN_OBJECT, f"No object at path {message.path}"
            )
        if message.message_type != MessageType.SIGNAL:
            return
        if message.path == NIGHT_LIGHT_PATH and message.interface == PROPS:
            refresh.set()
        elif message.interface == DBUS and message.member == "NameOwnerChanged":
            if message.body and message.body[0] == KWIN:
                refresh.set()

    def on_system_signal(message):
        if message.message_type != MessageType.SIGNAL:
            return
        if message.interface == PROPS and message.path in (
            "/org/freedesktop/UPower/PowerProfiles",
            "/net/hadess/PowerProfiles",
        ):
            refresh.set()
        elif message.interface == KBD_IFACE and message.member in ("BrightnessChanged", "BrightnessChangedWithSource"):
            refresh.set()
        elif message.interface == DBUS and message.member == "NameOwnerChanged":
            if message.body and message.body[0] in (
                "org.freedesktop.UPower.PowerProfiles",
                "net.hadess.PowerProfiles",
                UPOWER,
            ):
                refresh.set()

    session_bus.add_message_handler(on_session_signal)
    # Claim org.kde.plasmashell only when plasmashell is not running so PowerDevil routes
    # user-triggered brightness/kbd-backlight OSD calls to Quickshell (and never on idle dim).
    try:
        await session_bus.request_name(PLASMASHELL, NameFlag.DO_NOT_QUEUE)
    except Exception:
        pass
    await add_match(session_bus, f"type='signal',path='{NIGHT_LIGHT_PATH}',interface='{PROPS}',member='PropertiesChanged'")
    await add_match(session_bus, f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='{KWIN}'")

    if system_bus:
        system_bus.add_message_handler(on_system_signal)
        await add_match(system_bus, f"type='signal',path='/org/freedesktop/UPower/PowerProfiles',interface='{PROPS}',member='PropertiesChanged'")
        await add_match(system_bus, f"type='signal',path='/net/hadess/PowerProfiles',interface='{PROPS}',member='PropertiesChanged'")
        await add_match(system_bus, f"type='signal',path='{KBD_PATH}',interface='{KBD_IFACE}',member='BrightnessChanged'")
        await add_match(system_bus, f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='org.freedesktop.UPower.PowerProfiles'")
        await add_match(system_bus, f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='net.hadess.PowerProfiles'")

    async def refresh_loop():
        nonlocal power_target
        refresh.set()
        while True:
            await refresh.wait()
            refresh.clear()
            try:
                async with asyncio.timeout(5):
                    nl, (pp, target), kbd = await asyncio.gather(
                        query_night_light(session_bus),
                        query_power_profiles(system_bus),
                        query_kbd_backlight(system_bus),
                    )
                    power_target = target
                    publish({
                        "nightLight": nl,
                        "powerProfiles": pp,
                        "kbdBacklight": kbd,
                    })
            except TimeoutError:
                print("system-controls: D-Bus refresh timed out", file=sys.stderr, flush=True)

    async def handle_commands(requests):
        nonlocal power_target
        async for req in requests:
            cmd = req.get("command")
            try:
                if cmd == "setNightLight":
                    enabled = bool(req.get("enabled", False))
                    updates = {"Active": "true" if enabled else "false"}
                    if enabled:
                        updates["Mode"] = "Constant"
                    write_night_color_config(updates)
                    await session_bus.call(Message(
                        destination=KWIN, path="/KWin", interface=KWIN, member="reconfigure",
                    ))
                    refresh.set()
                elif cmd == "setNightLightTemperature":
                    temp = max(1700, min(6500, int(req.get("temperature", 4500))))
                    write_night_color_config({"NightTemperature": str(temp)})
                    await session_bus.call(Message(
                        destination=KWIN, path="/KWin", interface=KWIN, member="reconfigure",
                    ))
                    refresh.set()
                elif cmd == "setPowerProfile" and system_bus:
                    profile = str(req.get("profile", ""))
                    if not power_target:
                        power_target, _ = await find_power_profiles_service(system_bus)
                    if power_target and profile:
                        dest, path, iface = power_target
                        await system_bus.call(Message(
                            destination=dest, path=path, interface=PROPS, member="Set",
                            signature="ssv", body=[iface, "ActiveProfile", Variant("s", profile)],
                        ))
                        refresh.set()
                elif cmd == "setKbdBacklight" and system_bus:
                    level = max(0, int(req.get("brightness", 0)))
                    await system_bus.call(Message(
                        destination=UPOWER, path=KBD_PATH, interface=KBD_IFACE,
                        member="SetBrightness", signature="i", body=[level],
                    ))
                    refresh.set()
            except Exception as error:
                print(f"system-controls: command {cmd} failed: {error}", file=sys.stderr, flush=True)

    watcher = asyncio.create_task(refresh_loop())
    try:
        await run_commands(session_bus, handle_commands)
    finally:
        watcher.cancel()
        await asyncio.gather(watcher, return_exceptions=True)
        if system_bus and system_bus.connected:
            system_bus.disconnect()


if __name__ == "__main__":
    asyncio.run(main())

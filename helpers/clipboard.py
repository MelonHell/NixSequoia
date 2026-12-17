"""Watch and control KDE Klipper clipboard history over D-Bus."""

import asyncio
import json
import sys

from dbus_next import BusType, DBusError, Message, MessageType
from dbus_next.aio import MessageBus

from bus_commands import run_commands

DBUS = "org.freedesktop.DBus"
KLIPPER = "org.kde.klipper"
KLIPPER_PATH = "/klipper"
KLIPPER_IFACE = "org.kde.klipper.klipper"
MAX_ITEMS = 40


async def query_history(bus):
    try:
        reply = await bus.call(Message(
            destination=KLIPPER, path=KLIPPER_PATH, interface=KLIPPER_IFACE,
            member="getClipboardHistoryMenu",
        ))
    except (DBusError, ValueError, OSError):
        return {"available": False, "items": []}
    if reply.message_type == MessageType.ERROR or not reply.body:
        return {"available": False, "items": []}

    menu = reply.body[0] if isinstance(reply.body[0], list) else []
    count = min(len(menu), MAX_ITEMS)
    items = []
    seen = set()
    for idx in range(count):
        try:
            item_reply = await bus.call(Message(
                destination=KLIPPER, path=KLIPPER_PATH, interface=KLIPPER_IFACE,
                member="getClipboardHistoryItem", signature="i", body=[idx],
            ))
        except (DBusError, ValueError, OSError):
            continue
        if item_reply.message_type == MessageType.ERROR or not item_reply.body:
            continue
        text = str(item_reply.body[0])
        if not text or not text.strip() or text in seen:
            continue
        seen.add(text)
        lines = [line.strip() for line in text.splitlines() if line.strip()]
        preview = lines[0][:140] if lines else text.strip()[:140]
        subtitle = f"{len(lines)} lines" if len(lines) > 1 else ""
        items.append({
            "index": idx,
            "preview": preview,
            "text": text,
            "lineCount": len(lines),
            "charCount": len(text),
        })
    return {"available": True, "items": items}


async def add_match(bus, rule):
    try:
        await bus.call(Message(
            destination=DBUS, path="/org/freedesktop/DBus", interface=DBUS,
            member="AddMatch", signature="s", body=[rule],
        ))
    except (DBusError, OSError):
        pass


async def main():
    bus = await MessageBus(bus_type=BusType.SESSION).connect()
    refresh = asyncio.Event()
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

    def on_signal(message):
        if message.message_type != MessageType.SIGNAL:
            return
        if message.interface == KLIPPER_IFACE and message.member == "clipboardHistoryUpdated":
            refresh.set()
        elif message.interface == DBUS and message.member == "NameOwnerChanged":
            if message.body and message.body[0] == KLIPPER:
                refresh.set()

    bus.add_message_handler(on_signal)
    await add_match(bus, f"type='signal',path='{KLIPPER_PATH}',interface='{KLIPPER_IFACE}',member='clipboardHistoryUpdated'")
    await add_match(bus, f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='{KLIPPER}'")

    async def refresh_loop():
        refresh.set()
        while True:
            await refresh.wait()
            refresh.clear()
            try:
                async with asyncio.timeout(5):
                    state = await query_history(bus)
                    publish(state)
            except TimeoutError:
                print("clipboard: Klipper query timed out", file=sys.stderr, flush=True)

    async def handle_commands(requests):
        async for req in requests:
            cmd = req.get("command")
            try:
                if cmd == "select":
                    text = str(req.get("text", ""))
                    if text:
                        await bus.call(Message(
                            destination=KLIPPER, path=KLIPPER_PATH, interface=KLIPPER_IFACE,
                            member="setClipboardContents", signature="s", body=[text],
                        ))
                        refresh.set()
                elif cmd == "clear":
                    await bus.call(Message(
                        destination=KLIPPER, path=KLIPPER_PATH, interface=KLIPPER_IFACE,
                        member="clearClipboardHistory",
                    ))
                    refresh.set()
                elif cmd == "refresh":
                    refresh.set()
            except Exception as error:
                print(f"clipboard: command {cmd} failed: {error}", file=sys.stderr, flush=True)

    watcher = asyncio.create_task(refresh_loop())
    try:
        await run_commands(bus, handle_commands)
    finally:
        watcher.cancel()
        await asyncio.gather(watcher, return_exceptions=True)


if __name__ == "__main__":
    asyncio.run(main())

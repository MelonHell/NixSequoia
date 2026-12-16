"""Forward Unity LauncherEntry badges, progress, and urgency from the session bus to QML."""

import asyncio
import json
import math
import sys
from urllib.parse import unquote

from dbus_next import Message, MessageType
from dbus_next.aio import MessageBus


async def main():
    bus = await MessageBus().connect()
    entries = {}
    loop = asyncio.get_running_loop()
    stopped = asyncio.Event()
    flush_timer = None
    last_sent = None
    interface = "com.canonical.Unity.LauncherEntry"
    signatures = {
        "count": {"n", "q", "i", "u", "x", "t"},
        "count-visible": {"b"},
        "progress": {"d"},
        "progress-visible": {"b"},
        "urgent": {"b"},
    }

    class ParentWatch(asyncio.Protocol):
        def eof_received(self):
            stopped.set()
            return False

        def connection_lost(self, exc):
            stopped.set()

    stdin_transport = None
    try:
        stdin_transport, _ = await loop.connect_read_pipe(ParentWatch, sys.stdin)
    except (OSError, ValueError):
        pass

    def handle(message):
        nonlocal flush_timer
        if message.message_type != MessageType.SIGNAL:
            return
        if message.interface == interface and message.member == "Update" and message.signature == "sa{sv}":
            uri, changes = message.body
            if not uri.startswith("application://"):
                return
            app = unquote(uri.removeprefix("application://")).removesuffix(".desktop")
            update = {
                key: field.value for key, field in changes.items()
                if key in signatures and field.signature in signatures[key]
                and (key != "progress" or math.isfinite(field.value))
            }
            if not app or not update:
                return
            key = (message.sender, app)
            props = entries.pop(key, {})
            props.update(update)
            entries[key] = props
        elif (message.sender == "org.freedesktop.DBus" and message.interface == "org.freedesktop.DBus"
              and message.member == "NameOwnerChanged" and message.signature == "sss"):
            name, old, new = message.body
            if name != old or new:
                return
            expired = [key for key in entries if key[0] == old]
            if not expired:
                return
            for key in expired:
                del entries[key]
        else:
            return

        # Downloads report progress many times a second; send the latest state at most every 100 ms.
        if flush_timer is None:
            flush_timer = loop.call_later(0.1, flush)

    def flush():
        nonlocal flush_timer, last_sent
        flush_timer = None
        merged = {}
        for (_, app), props in entries.items():
            merged.setdefault(app, {}).update(props)
        if merged != last_sent:
            last_sent = merged
            try:
                print(json.dumps(merged), flush=True)
            except BrokenPipeError:
                stopped.set()

    bus.add_message_handler(handle)
    disconnected = asyncio.create_task(bus.wait_for_disconnect())
    disconnected.add_done_callback(lambda _: stopped.set())
    try:
        for rule in [
            f"type='signal',interface='{interface}',member='Update'",
            "type='signal',sender='org.freedesktop.DBus',member='NameOwnerChanged'",
        ]:
            reply = await bus.call(Message(destination="org.freedesktop.DBus", path="/org/freedesktop/DBus",
                                           interface="org.freedesktop.DBus", member="AddMatch",
                                           signature="s", body=[rule]))
            if reply.message_type == MessageType.ERROR:
                raise RuntimeError(reply.body)
        await stopped.wait()
    finally:
        if flush_timer is not None:
            flush_timer.cancel()
        if stdin_transport is not None:
            stdin_transport.close()
        if bus.connected:
            bus.disconnect()
        await asyncio.gather(disconnected, return_exceptions=True)


if __name__ == "__main__":
    asyncio.run(main())

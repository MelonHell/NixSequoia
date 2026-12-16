"""Hold the PowerManagement and ScreenSaver inhibitors on one session bus."""

import asyncio
import signal
import sys

from dbus_next import Message, MessageType
from dbus_next.aio import MessageBus


DBUS = "org.freedesktop.DBus"
DBUS_PATH = "/org/freedesktop/DBus"
TIMEOUT = 2
ENDPOINTS = (
    ("org.freedesktop.PowerManagement", "/org/freedesktop/PowerManagement/Inhibit", "org.freedesktop.PowerManagement.Inhibit"),
    ("org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver"),
)


async def call(bus, destination, path, interface, member, signature, body):
    message = Message(destination=destination, path=path, interface=interface,
                      member=member, signature=signature, body=body)
    try:
        reply = await asyncio.wait_for(bus.call(message), TIMEOUT)
    except TimeoutError as error:
        raise RuntimeError(f"{interface}.{member} timed out") from error
    if reply.message_type == MessageType.ERROR:
        raise RuntimeError(f"{interface}.{member}: {reply.error_name}")
    return reply


async def hold_leases(reason):
    stopped = asyncio.Event()
    watched = {service for service, _, _ in ENDPOINTS}
    lost = None
    acquired = []

    def owner_changed(message):
        nonlocal lost
        if (message.message_type == MessageType.SIGNAL and message.sender == DBUS
                and message.path == DBUS_PATH and message.interface == DBUS
                and message.member == "NameOwnerChanged" and message.signature == "sss"):
            service, old_owner, _ = message.body
            if service in watched and old_owner:
                lost = service
                stopped.set()

    loop = asyncio.get_running_loop()
    for sig in (signal.SIGTERM, signal.SIGINT):
        loop.add_signal_handler(sig, stopped.set)

    stdin_transport = None

    class ParentWatch(asyncio.Protocol):
        def eof_received(self):
            stopped.set()
            return False

        def connection_lost(self, exc):
            stopped.set()

    try:
        stdin_transport, _ = await loop.connect_read_pipe(ParentWatch, sys.stdin)
    except (OSError, ValueError):
        pass

    bus = MessageBus()
    disconnected = None
    try:
        await asyncio.wait_for(bus.connect(), TIMEOUT)
        disconnected = asyncio.create_task(bus.wait_for_disconnect())
        disconnected.add_done_callback(lambda _: stopped.set())
        bus.add_message_handler(owner_changed)
        for service, _, _ in ENDPOINTS:
            match = f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='{service}'"
            await call(bus, DBUS, DBUS_PATH, DBUS, "AddMatch", "s", [match])

        for service, path, interface in ENDPOINTS:
            if stopped.is_set():
                break
            owner_reply = await call(bus, DBUS, DBUS_PATH, DBUS, "GetNameOwner", "s", [service])
            owner, = owner_reply.body
            if stopped.is_set():
                break
            reply = await call(bus, owner, path, interface, "Inhibit", "ss", ["QuickShell", reason])
            if reply.signature != "u" or reply.sender != owner:
                raise RuntimeError(f"Invalid inhibitor reply from {service}")
            acquired.append((owner, path, interface, reply.body[0]))

        if not stopped.is_set() and bus.connected:
            try:
                print("active", flush=True)
            except BrokenPipeError:
                stopped.set()
            await stopped.wait()
        if lost:
            raise RuntimeError(f"Lost the D-Bus owner of {lost}")
        if not bus.connected:
            raise RuntimeError("Disconnected from the session bus")
    finally:
        if stdin_transport is not None:
            stdin_transport.close()
        if bus.connected:
            # Cookies are scoped to the original owner. Disconnecting also
            # releases any lease whose Inhibit reply never reached us.
            results = await asyncio.gather(*(
                call(bus, owner, path, interface, "UnInhibit", "u", [cookie])
                for owner, path, interface, cookie in acquired
            ), return_exceptions=True)
            if bus.connected:
                bus.disconnect()
            for result in results:
                if isinstance(result, Exception):
                    print(f"Keep Awake cleanup: {result}", file=sys.stderr)
        if disconnected is not None:
            try:
                await asyncio.wait_for(asyncio.gather(disconnected, return_exceptions=True), TIMEOUT)
            except TimeoutError:
                pass


if __name__ == "__main__":
    try:
        reason = (sys.argv[1] if len(sys.argv) > 1 else "").strip() or "Keep Awake"
        asyncio.run(hold_leases(reason))
    except Exception as error:
        print(f"Keep Awake: {error}", file=sys.stderr)
        sys.exit(1)

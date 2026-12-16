"""Forward primary network changes and realtime clock discontinuities to the shell."""

import asyncio
import errno
import json
import os
import sys
import time

from dbus_next import BusType, DBusError, Message, MessageType
from dbus_next.aio import MessageBus

NM = "org.freedesktop.NetworkManager"
NM_PATH = "/org/freedesktop/NetworkManager"
LOGIN = "org.freedesktop.login1"
DBUS = "org.freedesktop.DBus"
PROPS = DBUS + ".Properties"


def is_object_path(value):
    return isinstance(value, str) and value.startswith("/") and value != "/"


async def properties(bus, path, interface):
    if not isinstance(path, str) or not path.startswith("/"):
        return {}
    try:
        reply = await bus.call(Message(destination=NM, path=path, interface=PROPS,
                                       member="GetAll", signature="s", body=[interface]))
    except (DBusError, ValueError):
        return {}
    if reply.message_type == MessageType.ERROR or not reply.body:
        return {}
    return {key: value.value for key, value in reply.body[0].items()}


async def primary_connection(bus):
    root = await properties(bus, NM_PATH, NM)
    primary = root.get("PrimaryConnection", "/")
    if not is_object_path(primary):
        return {}
    active = await properties(bus, primary, NM + ".Connection.Active")
    if not active:
        return {}
    device_paths = [path for path in active.get("Devices", []) if is_object_path(path)]
    devices = await asyncio.gather(*(
        properties(bus, path, NM + ".Device") for path in device_paths
    ))
    return {
        "name": active.get("Id", ""),
        "type": active.get("Type", ""),
        "interfaces": [device["Interface"] for device in devices if device.get("Interface")],
    }


async def watch(bus, publish):
    refresh = asyncio.Event()

    def changed(message):
        if message.message_type != MessageType.SIGNAL:
            return
        if (message.interface == PROPS and message.signature == "sa{sv}as"
                and message.body[0].startswith(NM)):
            names = set(message.body[1]) | set(message.body[2])
            if names & {"PrimaryConnection", "Devices", "Id", "Type", "Interface"}:
                refresh.set()
        elif message.interface == DBUS and message.member == "NameOwnerChanged":
            refresh.set()
        elif (message.interface == LOGIN + ".Manager" and message.member == "PrepareForSleep"
              and message.signature == "b"):
            if not message.body[0]:
                publish(clock=True)

    bus.add_message_handler(changed)
    for rule in (
        f"type='signal',sender='{NM}',path_namespace='{NM_PATH}',interface='{PROPS}',member='PropertiesChanged'",
        f"type='signal',sender='{DBUS}',interface='{DBUS}',member='NameOwnerChanged',arg0='{NM}'",
        f"type='signal',sender='{LOGIN}',interface='{LOGIN}.Manager',member='PrepareForSleep'",
    ):
        reply = await bus.call(Message(destination=DBUS, path="/org/freedesktop/DBus", interface=DBUS,
                                       member="AddMatch", signature="s", body=[rule]))
        if reply.message_type == MessageType.ERROR:
            raise RuntimeError(reply.error_name)

    refresh.set()
    previous = None
    while True:
        await refresh.wait()
        refresh.clear()
        try:
            async with asyncio.timeout(5):
                primary = await primary_connection(bus)
        except TimeoutError:
            print("system-state: NetworkManager query timed out", file=sys.stderr, flush=True)
            continue
        if primary != previous:
            publish(primary=primary)
            previous = primary


async def main():
    loop = asyncio.get_running_loop()
    stopped = asyncio.Event()
    clock = os.timerfd_create(time.CLOCK_REALTIME, flags=os.TFD_NONBLOCK | os.TFD_CLOEXEC)
    stdin_transport = None

    def publish(**state):
        try:
            print(json.dumps(state), flush=True)
        except BrokenPipeError:
            stopped.set()

    class ParentWatch(asyncio.Protocol):
        def eof_received(self):
            stopped.set()
            return False

        def connection_lost(self, exc):
            stopped.set()

    def arm_clock():
        # A distant absolute deadline exists solely to request ECANCELED on clock steps.
        flags = os.TFD_TIMER_ABSTIME | os.TFD_TIMER_CANCEL_ON_SET
        os.timerfd_settime(clock, flags=flags, initial=time.time() + 86400)

    def clock_changed():
        stepped = False
        try:
            os.read(clock, 8)
        except BlockingIOError:
            return
        except OSError as error:
            if error.errno != errno.ECANCELED:
                raise
            stepped = True
        arm_clock()
        if stepped:
            publish(clock=True)

    bus = None
    try:
        try:
            stdin_transport, _ = await loop.connect_read_pipe(ParentWatch, sys.stdin)
        except (OSError, ValueError):
            pass
        arm_clock()
        loop.add_reader(clock, clock_changed)
        bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
        disconnected = asyncio.create_task(bus.wait_for_disconnect())
        disconnected.add_done_callback(lambda _: stopped.set())
        publish(clock=True)
        async with asyncio.TaskGroup() as group:
            monitor = group.create_task(watch(bus, publish))
            try:
                await stopped.wait()
            finally:
                monitor.cancel()
        await asyncio.gather(disconnected, return_exceptions=True)
    finally:
        if stdin_transport is not None:
            stdin_transport.close()
        if bus is not None and bus.connected:
            bus.disconnect()
        loop.remove_reader(clock)
        os.close(clock)


if __name__ == "__main__":
    asyncio.run(main())

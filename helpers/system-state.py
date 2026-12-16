"""Forward primary network changes and realtime clock discontinuities to the shell."""

import asyncio
import errno
import json
import os
import time

from dbus_next import BusType, Message, MessageType
from dbus_next.aio import MessageBus

NM = "org.freedesktop.NetworkManager"
NM_PATH = "/org/freedesktop/NetworkManager"
LOGIN = "org.freedesktop.login1"
DBUS = "org.freedesktop.DBus"
PROPS = DBUS + ".Properties"


def publish(**state):
    print(json.dumps(state), flush=True)


async def properties(bus, path, interface):
    reply = await bus.call(Message(destination=NM, path=path, interface=PROPS,
                                   member="GetAll", signature="s", body=[interface]))
    if reply.message_type == MessageType.ERROR:
        return {}
    return {key: value.value for key, value in reply.body[0].items()}


async def primary_connection(bus):
    root = await properties(bus, NM_PATH, NM)
    primary = root.get("PrimaryConnection", "/")
    if primary == "/":
        return {}
    active = await properties(bus, primary, NM + ".Connection.Active")
    devices = await asyncio.gather(*(
        properties(bus, path, NM + ".Device") for path in active.get("Devices", [])
    ))
    return {
        "name": active.get("Id", ""),
        "type": active.get("Type", ""),
        "interfaces": [device["Interface"] for device in devices if device.get("Interface")],
    }


async def watch(bus):
    refresh = asyncio.Event()

    def changed(message):
        if message.message_type != MessageType.SIGNAL:
            return
        if message.interface == PROPS and message.body[0].startswith(NM):
            names = set(message.body[1]) | set(message.body[2])
            if names & {"PrimaryConnection", "Devices", "Id", "Type", "Interface"}:
                refresh.set()
        elif message.interface == DBUS and message.member == "NameOwnerChanged":
            refresh.set()
        elif message.interface == LOGIN + ".Manager" and message.member == "PrepareForSleep":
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
        async with asyncio.timeout(5):
            primary = await primary_connection(bus)
        if primary != previous:
            publish(primary=primary)
            previous = primary


async def main():
    loop = asyncio.get_running_loop()
    clock = os.timerfd_create(time.CLOCK_REALTIME, flags=os.TFD_NONBLOCK | os.TFD_CLOEXEC)

    def arm_clock():
        # A distant absolute deadline exists solely to request ECANCELED on clock steps.
        flags = os.TFD_TIMER_ABSTIME | os.TFD_TIMER_CANCEL_ON_SET
        os.timerfd_settime(clock, flags=flags, initial=time.time() + 86400)

    def clock_changed():
        try:
            os.read(clock, 8)
        except BlockingIOError:
            return
        except OSError as error:
            if error.errno != errno.ECANCELED:
                raise
        arm_clock()
        publish(clock=True)

    try:
        arm_clock()
        loop.add_reader(clock, clock_changed)
        bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
        publish(clock=True)
        async with asyncio.TaskGroup() as group:
            monitor = group.create_task(watch(bus))
            try:
                await bus.wait_for_disconnect()
            finally:
                monitor.cancel()
    finally:
        loop.remove_reader(clock)
        os.close(clock)


if __name__ == "__main__":
    asyncio.run(main())

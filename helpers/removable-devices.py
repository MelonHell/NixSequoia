"""Expose removable UDisks drives to Quickshell over JSON lines."""

import asyncio
import json
import os
import traceback
from pathlib import Path

from dbus_next import BusType, Message, MessageType
from dbus_next.aio import MessageBus

from bus_commands import run_commands


UDISKS = "org.freedesktop.UDisks2"
ROOT = "/org/freedesktop/UDisks2"
BUS = "org.freedesktop.DBus"
OBJECTS = "org.freedesktop.DBus.ObjectManager"
PROPERTIES = "org.freedesktop.DBus.Properties"
BLOCK = f"{UDISKS}.Block"
DRIVE = f"{UDISKS}.Drive"
FILESYSTEM = f"{UDISKS}.Filesystem"
SWAP = f"{UDISKS}.Swapspace"


class DeviceError(Exception):
    def __init__(self, code, detail=""):
        self.code = code
        self.detail = detail


def contents(objects, path, interface):
    return {key: value.value for key, value in objects.get(path, {}).get(interface, {}).items()}


def mount_points(filesystem):
    return [os.fsdecode(bytes(value).rstrip(b"\0")) for value in filesystem.get("MountPoints", [])]


def emit(**payload):
    print(json.dumps(payload), flush=True)


class Devices:
    def __init__(self, bus):
        self.bus = bus
        self.owner = ""
        self.generation = 0
        self.changed = asyncio.Event()
        self.in_flight = set()
        self.next_id = 0
        self.identities = {}
        self.volumes = {}
        self.published = None

    async def call(self, destination, path, interface, member, signature="", body=None):
        request = Message(destination=destination, path=path, interface=interface,
                          member=member, signature=signature, body=body or [])
        try:
            result = await asyncio.wait_for(self.bus.call(request), 30)
        except TimeoutError:
            raise DeviceError("failed", f"{interface}.{member} timed out")
        if result.message_type == MessageType.ERROR:
            name = result.error_name.rsplit(".", 1)[-1]
            if name in {"ServiceUnknown", "NameHasNoOwner", "UnknownObject", "UnknownMethod"}:
                raise DeviceError("changed")
            if name in {"DeviceBusy", "Busy"}:
                raise DeviceError("busy")
            detail = result.body[0] if result.body and isinstance(result.body[0], str) else ""
            raise DeviceError("failed", detail)
        return result.body

    def handle_signal(self, message):
        if message.message_type != MessageType.SIGNAL:
            return
        if (message.sender == BUS and message.interface == BUS
                and message.member == "NameOwnerChanged" and message.signature == "sss"
                and message.body[0] == UDISKS):
            self.owner = message.body[2]
            self.generation += 1
            self.identities.clear()
            self.volumes.clear()
            self.changed.set()
        elif message.sender == self.owner and message.path.startswith(ROOT):
            if message.interface == OBJECTS:
                self.generation += 1
            if (message.interface == OBJECTS and message.member == "InterfacesRemoved"
                    and message.signature == "oas"):
                path, interfaces = message.body
                if DRIVE in interfaces:
                    self.identities.pop(path, None)
                if BLOCK in interfaces or FILESYSTEM in interfaces:
                    self.volumes.pop(path, None)
            self.changed.set()

    async def subscribe(self):
        for rule in (
            f"type='signal',sender='{BUS}',interface='{BUS}',member='NameOwnerChanged',arg0='{UDISKS}'",
            f"type='signal',sender='{UDISKS}',interface='{OBJECTS}',path='{ROOT}'",
            f"type='signal',sender='{UDISKS}',interface='{PROPERTIES}',path_namespace='{ROOT}'",
        ):
            await self.call(BUS, "/org/freedesktop/DBus", BUS, "AddMatch", "s", [rule])
        generation = self.generation
        try:
            owner, = await self.call(BUS, "/org/freedesktop/DBus", BUS, "GetNameOwner", "s", [UDISKS])
            # The bus can deliver a newer NameOwnerChanged alongside the reply.
            if self.generation == generation:
                self.owner = owner
        except DeviceError:
            # Plasma usually activates UDisks. Request activation when starting before KDE.
            try:
                await self.call(BUS, "/org/freedesktop/DBus", BUS, "StartServiceByName", "su", [UDISKS, 0])
            except DeviceError:
                pass
        self.changed.set()

    async def snapshot(self):
        owner = self.owner
        if not owner:
            raise DeviceError("changed")
        for _ in range(16):
            generation = self.generation
            objects, = await self.call(owner, ROOT, OBJECTS, "GetManagedObjects")
            if self.owner != owner:
                raise DeviceError("changed")
            if self.generation == generation:
                return owner, objects
        raise DeviceError("changed")

    def identity(self, table, path, fingerprint):
        previous = table.get(path)
        if previous and previous[0] == fingerprint:
            return previous[1]
        self.next_id += 1
        table[path] = fingerprint, self.next_id
        return self.next_id

    def model(self, owner, objects):
        drives = {}
        for path, interfaces in objects.items():
            if DRIVE not in interfaces:
                continue
            properties = contents(objects, path, DRIVE)
            if not (properties.get("ConnectionBus") == "usb" or properties.get("MediaRemovable")
                    or properties.get("Optical") or properties.get("Media", "").startswith("flash_sd")):
                continue
            fingerprint = (owner, properties.get("TimeDetected"), properties.get("TimeMediaDetected"))
            drives[path] = {
                "id": self.identity(self.identities, path, fingerprint),
                "label": " ".join(part for part in (properties.get("Vendor", "").strip(), properties.get("Model", "").strip()) if part),
                "volumes": [],
            }
        volumes = {}
        for path, interfaces in objects.items():
            if FILESYSTEM not in interfaces or BLOCK not in interfaces:
                continue
            block = contents(objects, path, BLOCK)
            drive = block.get("Drive")
            if drive not in drives or block.get("HintSystem") or block.get("HintIgnore"):
                continue
            if not block.get("Size") or "/" in mount_points(contents(objects, path, FILESYSTEM)):
                continue
            device = os.fsdecode(bytes(block.get("PreferredDevice", b"")).rstrip(b"\0"))
            fingerprint = (drives[drive]["id"], block.get("IdUUID"), block.get("DeviceNumber"))
            volume = {
                "id": self.identity(self.volumes, path, fingerprint),
                "label": block.get("IdLabel") or block.get("HintName") or Path(device).name,
            }
            drives[drive]["volumes"].append(volume)
            volumes[volume["id"]] = drive, path
        self.identities = {path: value for path, value in self.identities.items() if path in drives}
        visible_paths = {path for _, path in volumes.values()}
        self.volumes = {path: value for path, value in self.volumes.items() if path in visible_paths}
        for drive in drives.values():
            drive["volumes"].sort(key=lambda volume: volume["label"].casefold())
            if not drive["label"] and drive["volumes"]:
                drive["label"] = drive["volumes"][0]["label"]
        return drives, volumes

    async def refresh(self):
        while True:
            await self.changed.wait()
            self.changed.clear()
            try:
                owner, objects = await self.snapshot()
                drives, _ = self.model(owner, objects)
                visible = sorted((drive for drive in drives.values() if drive["volumes"]),
                                 key=lambda drive: drive["label"].casefold())
            except DeviceError:
                visible = []
            except Exception:
                # An unexpected UDisks shape must not take the helper down with its running operations.
                traceback.print_exc()
                continue
            # Unrelated property changes must not rebuild the popup's list.
            if visible != self.published:
                self.published = visible
                emit(drives=visible)

    async def current(self, drive_id):
        owner, objects = await self.snapshot()
        drives, volumes = self.model(owner, objects)
        for path, drive in drives.items():
            if drive["id"] == drive_id and drive["volumes"]:
                return owner, objects, path, volumes
        raise DeviceError("changed")

    async def mount(self, owner, objects, drive_id, volume_id, volume):
        paths = mount_points(contents(objects, volume, FILESYSTEM))
        if not paths:
            result = await self.call(owner, volume, FILESYSTEM, "Mount", "a{sv}", [{}])
            paths = result
            current_owner, _, drive, volumes = await self.current(drive_id)
            if current_owner != owner or volumes.get(volume_id) != (drive, volume):
                raise DeviceError("changed")
        if owner != self.owner or not paths or not Path(paths[0]).is_absolute():
            raise DeviceError("changed")

        return Path(paths[0]).as_uri()

    def removal_state(self, objects, drive):
        options = contents(objects, drive, DRIVE)
        sibling_id = options.get("SiblingId")
        optical = options.get("Optical") and options.get("Ejectable")
        power_off = options.get("CanPowerOff") and not optical
        related = {drive}
        if power_off and sibling_id:
            related.update(path for path in objects if contents(objects, path, DRIVE).get("SiblingId") == sibling_id)

        mounted = []
        for path in objects:
            block = contents(objects, path, BLOCK)
            if not block:
                continue
            backing = contents(objects, block.get("CryptoBackingDevice"), BLOCK)
            assigned = block.get("Drive") if block.get("Drive") != "/" else backing.get("Drive")
            if assigned not in related:
                continue
            paths = mount_points(contents(objects, path, FILESYSTEM))
            active_swap = contents(objects, path, SWAP).get("Active")
            # System-configured mounts, active mappings and shared active media require
            # explicit treatment outside the removable-filesystem menu.
            if backing or active_swap or (paths and (assigned != drive or block.get("HintSystem")
                                                       or block.get("HintIgnore") or "/" in paths)):
                raise DeviceError("busy")
            if paths:
                mounted.append((max(location.count("/") for location in paths), len(paths), path))
        return optical, power_off, mounted

    async def remove(self, drive_id):
        remaining = None
        while True:
            owner, objects, drive, _ = await self.current(drive_id)
            eject, power_off, mounted = self.removal_state(objects, drive)
            if not mounted:
                break
            total_mounts = sum(count for _, count, _ in mounted)
            if remaining is not None and total_mounts >= remaining:
                raise DeviceError("busy")
            remaining = total_mounts
            _, _, path = max(mounted)
            await self.call(owner, path, FILESYSTEM, "Unmount", "a{sv}", [{}])
        if eject:
            await self.call(owner, drive, DRIVE, "Eject", "a{sv}", [{}])
        elif power_off:
            await self.call(owner, drive, DRIVE, "PowerOff", "a{sv}", [{}])
        if self.owner != owner:
            raise DeviceError("changed")
        return "removed" if eject or power_off else "unmounted"

    async def operate(self, operation, drive_id, volume_id):
        if drive_id in self.in_flight:
            return
        self.in_flight.add(drive_id)
        emit(operation=operation, id=drive_id, status="working")
        try:
            owner, objects, drive, volumes = await self.current(drive_id)
            if operation == "open":
                volume_drive, volume = volumes.get(volume_id, (None, None))
                if volume_drive != drive:
                    raise DeviceError("changed")
                uri = await self.mount(owner, objects, drive_id, volume_id, volume)
                emit(operation=operation, id=drive_id, status="mounted", uri=uri)
            else:
                emit(operation=operation, id=drive_id, status=await self.remove(drive_id))
        except DeviceError as error:
            emit(operation=operation, id=drive_id, status=error.code, detail=error.detail)
        except Exception as error:
            traceback.print_exc()
            emit(operation=operation, id=drive_id, status="failed", detail=str(error))
        finally:
            self.in_flight.discard(drive_id)
            self.changed.set()

    async def run(self, requests):
        self.bus.add_message_handler(self.handle_signal)
        try:
            await self.subscribe()
            async with asyncio.TaskGroup() as group:
                jobs = {group.create_task(self.refresh())}
                async for request in requests:
                    operation = request.get("operation")
                    drive_id = request.get("id")
                    if operation in {"open", "remove"} and isinstance(drive_id, int) and not isinstance(drive_id, bool):
                        task = group.create_task(self.operate(operation, drive_id, request.get("volume")))
                        jobs.add(task)
                        task.add_done_callback(jobs.discard)
                for job in jobs:
                    job.cancel()
        finally:
            self.bus.remove_message_handler(self.handle_signal)


async def main():
    bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
    await run_commands(bus, Devices(bus).run)


if __name__ == "__main__":
    asyncio.run(main())

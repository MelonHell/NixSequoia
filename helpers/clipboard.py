"""Watch and control clipboard history for NixSequoia.

Uses KDE Klipper over D-Bus when plasmashell/klipper is active, and falls back
to a standalone Wayland wl-clipboard watcher + persisted history when
plasmashell is disabled.
"""

import asyncio
import base64
import json
import os
import shutil
import sys
from pathlib import Path

from dbus_next import BusType, DBusError, Message, MessageType
from dbus_next.aio import MessageBus

from bus_commands import run_commands

DBUS = "org.freedesktop.DBus"
KLIPPER = "org.kde.klipper"
KLIPPER_PATH = "/klipper"
KLIPPER_IFACE = "org.kde.klipper.klipper"
MAX_ITEMS = 40
MAX_BYTES = 65536


def format_item(index: int, text: str) -> dict:
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    preview = lines[0][:140] if lines else text.strip()[:140]
    return {
        "index": index,
        "preview": preview,
        "text": text,
        "lineCount": len(lines),
        "charCount": len(text),
    }


def history_file() -> Path:
    state_home = Path(os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state")
    return state_home / "sequoia-shell" / "clipboard.json"


def load_saved_history() -> list[str]:
    path = history_file()
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(raw, list):
            return []
        out = []
        seen = set()
        for entry in raw:
            if not isinstance(entry, str) or not entry.strip() or entry in seen:
                continue
            seen.add(entry)
            out.append(entry)
            if len(out) >= MAX_ITEMS:
                break
        return out
    except (OSError, ValueError):
        return []


def save_history(entries: list[str]) -> None:
    path = history_file()
    try:
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(".tmp")
        fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(entries[:MAX_ITEMS], handle, ensure_ascii=False)
        os.replace(tmp, path)
    except OSError as error:
        print(f"clipboard: failed to save history: {error}", file=sys.stderr, flush=True)


async def klipper_running(bus: MessageBus) -> bool:
    try:
        reply = await bus.call(Message(
            destination=DBUS, path="/org/freedesktop/DBus", interface=DBUS,
            member="NameHasOwner", signature="s", body=[KLIPPER],
        ))
        return reply.message_type != MessageType.ERROR and bool(reply.body and reply.body[0])
    except (DBusError, ValueError, OSError):
        return False


async def query_klipper_history(bus: MessageBus) -> dict:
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
        items.append(format_item(idx, text))
    return {"available": True, "items": items}


async def add_match(bus: MessageBus, rule: str) -> None:
    try:
        await bus.call(Message(
            destination=DBUS, path="/org/freedesktop/DBus", interface=DBUS,
            member="AddMatch", signature="s", body=[rule],
        ))
    except (DBusError, OSError):
        pass


async def run_klipper_backend(bus: MessageBus) -> None:
    refresh = asyncio.Event()
    last_sent = None

    def publish(state: dict) -> None:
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
                    state = await query_klipper_history(bus)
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


async def run_wayland_backend(bus: MessageBus) -> None:
    wl_paste = shutil.which("wl-paste")
    wl_copy = shutil.which("wl-copy")
    entries: list[str] = load_saved_history()
    last_sent = None
    copy_proc: asyncio.subprocess.Process | None = None

    def publish(force: bool = False) -> None:
        nonlocal last_sent
        state = {
            "available": bool(wl_paste),
            "items": [format_item(idx, text) for idx, text in enumerate(entries)],
        }
        if not force and state == last_sent:
            return
        last_sent = state
        try:
            print(json.dumps(state), flush=True)
        except BrokenPipeError:
            pass

    def record(text: str) -> None:
        if not text or not text.strip() or "\x00" in text:
            return
        if entries and entries[0] == text:
            return
        updated = [text, *(item for item in entries if item != text)][:MAX_ITEMS]
        entries[:] = updated
        save_history(entries)
        publish()

    async def set_clipboard(text: str) -> None:
        nonlocal copy_proc
        if not wl_copy:
            return
        if copy_proc is not None and copy_proc.returncode is None:
            try:
                copy_proc.terminate()
            except ProcessLookupError:
                pass
        try:
            copy_proc = await asyncio.create_subprocess_exec(
                wl_copy, "--type", "text/plain;charset=utf-8",
                stdin=asyncio.subprocess.PIPE,
                stdout=asyncio.subprocess.DEVNULL,
                stderr=asyncio.subprocess.DEVNULL,
            )
            assert copy_proc.stdin is not None
            copy_proc.stdin.write(text.encode("utf-8"))
            copy_proc.stdin.close()
        except OSError as error:
            print(f"clipboard: wl-copy failed: {error}", file=sys.stderr, flush=True)

    async def watch_loop() -> None:
        publish(force=True)
        if not wl_paste:
            return
        emit_snippet = (
            "import base64, sys; "
            f"data = sys.stdin.buffer.read({MAX_BYTES}); "
            "print(base64.b64encode(data).decode('ascii'), flush=True)"
        )
        while True:
            proc = None
            try:
                proc = await asyncio.create_subprocess_exec(
                    wl_paste, "--no-newline", "--type", "text", "--watch",
                    sys.executable, "-c", emit_snippet,
                    stdin=asyncio.subprocess.DEVNULL,
                    stdout=asyncio.subprocess.PIPE,
                    stderr=asyncio.subprocess.DEVNULL,
                    # Base64 expands MAX_BYTES by 4/3 (~87 KiB), exceeding asyncio's default 64 KiB line limit.
                    limit=MAX_BYTES * 2,
                )
                assert proc.stdout is not None
                while True:
                    raw_line = await proc.stdout.readline()
                    if not raw_line:
                        break
                    encoded = raw_line.strip()
                    if not encoded:
                        continue
                    try:
                        decoded = base64.b64decode(encoded).decode("utf-8")
                    except (ValueError, UnicodeDecodeError):
                        continue
                    record(decoded)
                await proc.wait()
            except asyncio.CancelledError:
                raise
            except Exception as error:
                print(f"clipboard: wl-paste watcher error: {error}", file=sys.stderr, flush=True)
            finally:
                if proc is not None and proc.returncode is None:
                    try:
                        proc.terminate()
                        await asyncio.wait_for(proc.wait(), timeout=2)
                    except TimeoutError:
                        proc.kill()
                        await proc.wait()
                    except ProcessLookupError:
                        pass
            await asyncio.sleep(2)

    async def handle_commands(requests):
        async for req in requests:
            cmd = req.get("command")
            try:
                if cmd == "select":
                    text = str(req.get("text", ""))
                    if text:
                        record(text)
                        await set_clipboard(text)
                elif cmd == "clear":
                    entries.clear()
                    save_history(entries)
                    if wl_copy:
                        proc = await asyncio.create_subprocess_exec(
                            wl_copy, "--clear",
                            stdin=asyncio.subprocess.DEVNULL,
                            stdout=asyncio.subprocess.DEVNULL,
                            stderr=asyncio.subprocess.DEVNULL,
                        )
                        await proc.wait()
                    publish(force=True)
                elif cmd == "refresh":
                    publish(force=True)
            except Exception as error:
                print(f"clipboard: command {cmd} failed: {error}", file=sys.stderr, flush=True)

    watcher = asyncio.create_task(watch_loop())
    try:
        await run_commands(bus, handle_commands)
    finally:
        watcher.cancel()
        await asyncio.gather(watcher, return_exceptions=True)
        if copy_proc is not None and copy_proc.returncode is None:
            try:
                copy_proc.terminate()
            except ProcessLookupError:
                pass


async def main() -> None:
    bus = await MessageBus(bus_type=BusType.SESSION).connect()
    try:
        if await klipper_running(bus):
            await run_klipper_backend(bus)
        else:
            await run_wayland_backend(bus)
    finally:
        bus.disconnect()


if __name__ == "__main__":
    asyncio.run(main())

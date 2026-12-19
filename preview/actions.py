"""Fixed operations for the opt-in headless preview session."""

import json
import os
from pathlib import Path
import subprocess
import time

EXCHANGE = Path("/tmp/xchg/preview")
SHELL = "sequoia-shell.service"
CONFIG = Path("/etc/xdg/quickshell/sequoia-shell")
SCREEN_SAVER = ("org.freedesktop.ScreenSaver", "/ScreenSaver", "org.freedesktop.ScreenSaver")


def command(*args):
    return subprocess.run(args, capture_output=True, text=True, check=True, timeout=10).stdout.strip()


def shell_status():
    pid = int(command("systemctl", "--user", "show", SHELL, "-p", "MainPID", "--value"))
    if not pid:
        raise RuntimeError("Quickshell is not running")
    log = command("journalctl", "--user", "--no-pager", "-u", SHELL, f"_PID={pid}", "-n", "60")
    if "Configuration Loaded" not in log:
        raise RuntimeError("Quickshell has not loaded its configuration")
    return f"Pid={pid} Tree={CONFIG.resolve()}\n{log}"


def desktop():
    command("systemctl", "--user", "is-active", "plasma-kwin_wayland.service", SHELL)
    outputs = json.loads(command("kscreen-doctor", "-j"))["outputs"]
    connected = sorted(output["name"] for output in outputs if output["connected"] and output["enabled"])
    if connected != ["Virtual-1", "Virtual-2"]:
        raise RuntimeError(f"Expected two enabled virtual outputs, got {connected}")
    shell_status()
    return "Ready on Virtual-1 and Virtual-2"


def check_dolphin():
    ids = command("kdotool", "search", "--class", r"^org\.kde\.dolphin$")
    if not ids:
        raise RuntimeError("Dolphin window is missing")
    return f"Dolphin window: {ids}"


def dolphin():
    subprocess.Popen(
        ["dolphin", "--new-window", str(Path.home())],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
    )
    deadline = time.monotonic() + 40
    while True:
        try:
            return check_dolphin()
        except (RuntimeError, subprocess.SubprocessError):
            if time.monotonic() >= deadline:
                raise RuntimeError("Dolphin did not open a window before the deadline") from None
            time.sleep(1)


def spotlight():
    # The command is void. Some QuickShell versions print IPC errors with status 0.
    output = command("qs", "--no-color", "ipc", "-p", str(CONFIG), "--any-display", "call", "spotlight", "toggleApps")
    if output:
        raise RuntimeError(output)
    return "Spotlight toggled"


def notify():
    command("notify-send", "-a", "Preview", "-t", "30000", "Preview banner", "Notification body for the screenshot")
    return "Notification sent"


def geometry():
    # Logical rectangles: KWin maps the tablet's absolute axes onto them, not onto the pixel sizes.
    outputs = json.loads(command("kscreen-doctor", "-j"))["outputs"]
    return json.dumps([
        {
            "x": o["pos"]["x"],
            "y": o["pos"]["y"],
            "w": o["size"]["width"] / o["scale"],
            "h": o["size"]["height"] / o["scale"],
        }
        for o in sorted(outputs, key=lambda o: o["name"])
        if o["connected"] and o["enabled"]
    ])


def lock():
    command("busctl", "--user", "call", *SCREEN_SAVER, "Lock")
    deadline = time.monotonic() + 20
    while command("busctl", "--user", "call", *SCREEN_SAVER, "GetActive") != "b true":
        if time.monotonic() >= deadline:
            raise RuntimeError("KScreenLocker did not activate before the deadline")
        time.sleep(0.25)
    return "KScreenLocker is active"


ACTIONS = {
    "desktop": desktop,
    "check-dolphin": check_dolphin,
    "dolphin": dolphin,
    "geometry": geometry,
    "lock": lock,
    "notify": notify,    "shell-status": shell_status,
    "toggle-spotlight": spotlight,
}


def log(message):
    # The exchange directory is shared with the host, which prints this file when a step fails.
    with (EXCHANGE / "agent.log").open("a") as file:
        print(time.strftime("%H:%M:%S"), message, file=file, flush=True)


def serve():
    EXCHANGE.mkdir(exist_ok=True)
    (EXCHANGE / "ready").touch()
    while True:
        for request in sorted(EXCHANGE.glob("*.request")):
            name = request.read_text().strip()
            request.unlink()
            log(f"{request.name}: {name}")
            try:
                output = ACTIONS[name]()
                result = {"ok": True, "output": output}
            except Exception as error:
                detail = getattr(error, "stderr", None) or getattr(error, "stdout", None) or repr(error)
                result = {"ok": False, "output": detail}
            log(f"{request.name}: {result['ok']} {result['output'][:200]!r}")
            response = request.with_suffix(".pending")
            response.write_text(json.dumps(result))
            os.replace(response, request.with_suffix(".result"))
        time.sleep(0.25)


if __name__ == "__main__":
    serve()

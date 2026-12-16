"""Capture validated PNGs from both QEMU heads after fixed guest actions."""

from contextlib import contextmanager
import json
import os
from pathlib import Path
import re
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import time

from PIL import Image, ImageChops

SAMPLE_SIZE = (160, 100)
SAMPLE_PIXELS = SAMPLE_SIZE[0] * SAMPLE_SIZE[1]


class PreviewError(RuntimeError):
    pass


class BlankScreenshot(PreviewError):
    pass


class Preview:
    def __init__(self, root, vm):
        self.root = root
        self.exchange = root / "xchg" / "preview"
        self.socket = root / "qmp"
        self.log = root / "vm.log"
        self.counter = 0
        self.locked = False
        self.bounds = None
        env = dict(
            os.environ,
            TMPDIR=str(root),
            USE_TMPDIR="1",
            NIX_DISK_IMAGE=str(root / "disk.qcow2"),
            QEMU_OPTS=f"-qmp unix:{self.socket},server=on,wait=off -serial file:{root / 'serial.log'} -monitor none",
        )
        with self.log.open("wb") as log:
            self.process = subprocess.Popen([vm], env=env, stdout=log, stderr=log, start_new_session=True)

    def close(self):
        try:
            os.killpg(self.process.pid, signal.SIGTERM)
            self.process.wait(timeout=10)
        except ProcessLookupError:
            self.process.wait()
        except subprocess.TimeoutExpired:
            os.killpg(self.process.pid, signal.SIGKILL)
            self.process.wait()

    def wait_for(self, path, timeout):
        deadline = time.monotonic() + timeout
        while not path.exists():
            if self.process.poll() is not None:
                raise PreviewError(f"VM exited with status {self.process.returncode}")
            if time.monotonic() >= deadline:
                raise PreviewError(f"Timed out waiting for {path.name}")
            time.sleep(0.25)

    def run(self, action):
        before_lock = self.sample_scanouts() if action == "lock" and not self.locked else None
        self.counter += 1
        request = self.exchange / f"{self.counter}.request"
        staging = request.with_suffix(".tmp")
        staging.write_text(action)
        staging.rename(request)
        reply = request.with_suffix(".result")
        self.wait_for(reply, 60)
        result = json.loads(reply.read_text())
        reply.unlink()
        if result["ok"] and before_lock:
            if not self.wait_for_lock(before_lock):
                return False, "Lock screen did not paint on both outputs before the deadline"
            self.locked = True
            return True, "Lock screen is ready on both outputs"
        return result["ok"], result["output"]

    def ready(self):
        self.wait_for(self.exchange / "ready", 600)
        deadline = time.monotonic() + 180
        while True:
            ok, detail = self.run("desktop")
            if ok:
                try:
                    for path in self.capture():
                        validate_png(path)
                except BlankScreenshot as error:
                    detail = str(error)
                else:
                    return
            if time.monotonic() >= deadline:
                raise PreviewError(f"Desktop is not ready: {detail}")
            time.sleep(2)

    @contextmanager
    def qmp(self):
        self.wait_for(self.socket, 10)
        with socket.socket(socket.AF_UNIX) as sock:
            sock.settimeout(10)
            sock.connect(str(self.socket))
            with sock.makefile("rwb") as monitor:
                if "QMP" not in json.loads(monitor.readline()):
                    raise PreviewError("Invalid QMP greeting")

                def request(command, **arguments):
                    self.counter += 1
                    monitor.write(json.dumps({
                        "execute": command, "arguments": arguments, "id": self.counter,
                    }).encode() + b"\n")
                    monitor.flush()
                    while line := monitor.readline():
                        response = json.loads(line)
                        if response.get("id") != self.counter:
                            continue
                        if "return" in response:
                            return response["return"]
                        raise PreviewError(f"QMP {command} {arguments}: {response}")
                    raise PreviewError(f"QMP disconnected during {command}")

                request("qmp_capabilities")
                yield request

    def capture(self):
        paths = [self.root / f"head-{head}.png" for head in (0, 1)]
        with self.qmp() as qmp:
            for head, path in enumerate(paths):
                path.unlink(missing_ok=True)
                qmp("screendump", filename=str(path), device="preview-gpu", head=head, format="png")
        return paths

    def send_input(self, *events):
        with self.qmp() as qmp:
            qmp("input-send-event", device="preview-gpu", head=0, events=list(events))

    def key(self, name):
        for down in (True, False):
            self.send_input({"type": "key", "data": {"down": down, "key": {"type": "qcode", "data": name}}})
            time.sleep(0.1)

    def layout(self):
        # The tablet's 0..32767 axes span the bounding box of all outputs in logical pixels.
        if not self.bounds:
            ok, detail = self.run("geometry")
            if not ok:
                raise PreviewError(f"Cannot read output geometry: {detail}")
            rects = json.loads(detail)
            self.bounds = max(r["x"] + r["w"] for r in rects), max(r["y"] + r["h"] for r in rects)
        return self.bounds

    def point(self, spec, press):
        x, y, button = (spec.split(",") + ["left"])[:3]
        for axis, value, size in zip(("x", "y"), (x, y), self.layout()):
            self.send_input({"type": "abs", "data": {"axis": axis, "value": int(int(value) * 32767 / size)}})
        time.sleep(0.3)
        if press:
            for down in (True, False):
                self.send_input({"type": "btn", "data": {"down": down, "button": button}})
                time.sleep(0.15)

    def sample_scanouts(self):
        frames = []
        for path in self.capture():
            with Image.open(path) as image:
                frames.append(sample_frame(image))
        return frames

    def wait_for_lock(self, desktop):
        # KScreenLocker reports active as soon as it starts the greeter.
        # Wait for both scanouts to change substantially and settle.
        deadline = time.monotonic() + 50
        previous = None
        while time.monotonic() < deadline:
            frames = self.sample_scanouts()
            painted = all(
                has_picture(frame) and changed_pixels(frame, before) >= SAMPLE_PIXELS * 0.02
                for frame, before in zip(frames, desktop, strict=True)
            )
            if painted and previous and all(
                changed_pixels(frame, last) < SAMPLE_PIXELS * 0.005
                for frame, last in zip(frames, previous, strict=True)
            ):
                return True
            previous = frames if painted else None
            time.sleep(1)
        return False

    def shot(self, out, name):
        paths = self.capture()
        for path in paths:
            validate_png(path)
        for index, path in enumerate(paths, 1):
            target = out / f"{name}-{index}.png"
            with tempfile.NamedTemporaryFile(dir=out, delete=False) as staging:
                temporary = Path(staging.name)
                try:
                    with path.open("rb") as contents:
                        shutil.copyfileobj(contents, staging)
                    staging.close()
                    temporary.replace(target)
                finally:
                    temporary.unlink(missing_ok=True)
            print(target, flush=True)

    def diagnostics(self):
        for log in (self.log, self.root / "serial.log", self.exchange / "agent.log"):
            if log.is_file():
                lines = log.read_text(errors="replace").splitlines()
                print(f"--- {log.name}", *lines[-20:], sep="\n", file=sys.stderr)


def sample_frame(image):
    return image.convert("L").resize(SAMPLE_SIZE)


def has_picture(frame):
    # A hardware cursor alone also changes a few pixels on a black scanout.
    return max(frame.histogram()) < SAMPLE_PIXELS * 0.99


def changed_pixels(first, second):
    return sum(ImageChops.difference(first, second).histogram()[20:])


def validate_png(path):
    with Image.open(path) as image:
        if image.format != "PNG" or image.width < 320 or image.height < 200:
            raise PreviewError(f"Invalid screenshot {path.name}: {image.format}, {image.size}")
        image.verify()
    with Image.open(path) as image:
        if not has_picture(sample_frame(image)):
            raise BlankScreenshot(f"Blank screenshot {path.name}")


USAGE = """usage: plasma-preview-shot OUTDIR STEP VALUE [STEP VALUE...]
  shot NAME        write both outputs as NAME-1.png and NAME-2.png
  run ACTION       required guest action
  try ACTION       guest action whose failure is reported but allowed
  wait SECONDS     pause for rendering or animations
  key QCODE        press and release a key (QEMU qcode, e.g. meta_l, esc)
  move X,Y         pointer position on the first output
  click X,Y[,BTN]  move and press BTN (left by default; right, middle)

Actions: desktop, dolphin, check-dolphin, geometry, lock, notify, shell-status, toggle-spotlight
Example: plasma-preview-shot /tmp/sequoia-shots run lock shot lockscreen
SHARED_DIR may point to a NixSequoia working tree root for hot reload."""


def parse_steps(args):
    if not args or len(args) % 2:
        raise ValueError("Expected one value per step")
    steps = list(zip(args[::2], args[1::2], strict=True))
    for step, value in steps:
        if step not in {"shot", "run", "try", "wait", "key", "move", "click"}:
            raise ValueError(f"Unknown step: {step}")
        if step == "shot" and not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9._-]*", value):
            raise ValueError(f"Invalid screenshot name: {value}")
        if step == "wait" and not 0 <= float(value) <= 600:
            raise ValueError(f"Invalid wait time: {value}")
        if step == "key" and not re.fullmatch(r"[a-z0-9_]+", value):
            raise ValueError(f"Invalid qcode: {value}")
        if step in {"move", "click"} and not re.fullmatch(r"\d+,\d+(,(left|right|middle))?", value):
            raise ValueError(f"Invalid pointer position: {value}")
    return steps


def main(vm, args):
    if not args or args == ["--help"]:
        print(USAGE)
        return 0 if args else 2
    try:
        steps = parse_steps(args[1:])
        out = Path(args[0]).resolve()
        out.mkdir(parents=True, exist_ok=True)
    except (OSError, ValueError) as error:
        print(error, USAGE, sep="\n", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="plasma-shot-", dir="/tmp") as temporary:
        preview = Preview(Path(temporary), vm)
        try:
            preview.ready()
            for step, value in steps:
                if step == "shot":
                    preview.shot(out, value)
                elif step == "wait":
                    time.sleep(float(value))
                elif step == "key":
                    preview.key(value)
                elif step in {"move", "click"}:
                    preview.point(value, step == "click")
                else:
                    ok, output = preview.run(value)
                    if ok:
                        print(output, flush=True)
                    elif step == "run":
                        raise PreviewError(f"Required action {value} failed: {output}")
                    else:
                        print(f"Optional action {value} failed: {output}", file=sys.stderr)
        except (OSError, ValueError, PreviewError) as error:
            print(f"plasma-preview-shot: {error}", file=sys.stderr)
            preview.diagnostics()
            return 1
        finally:
            preview.close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2:]))

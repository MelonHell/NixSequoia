"""Map each QEMU tablet's unit square into its part of KWin's logical desktop."""

import subprocess
from pathlib import Path

from PyQt6.QtCore import QFileSystemWatcher, QTimer
from PyQt6.QtGui import QGuiApplication


outputs = {"QEMU QEMU USB Tablet": "Virtual-1", "QEMU Virtio Tablet": "Virtual-2"}
app = QGuiApplication([])
update = QTimer()
update.setSingleShot(True)


def calibrate():
    screens = {screen.name(): screen for screen in app.screens()}
    for name_file in Path("/sys/class/input").glob("event*/device/name"):
        try:
            output = outputs.get(name_file.read_text().strip())
        except FileNotFoundError:
            continue
        screen = screens.get(output)
        if screen is None:
            continue

        rect = screen.geometry()
        desktop = screen.virtualGeometry()
        # KWin transforms absolute events across the entire desktop. Keep even
        # the maximum tablet coordinate inside the target screen's last pixel.
        sx = (rect.width() - 1) / desktop.width()
        sy = (rect.height() - 1) / desktop.height()
        dx = (rect.x() - desktop.x()) / desktop.width()
        dy = (rect.y() - desktop.y()) / desktop.height()
        matrix = f"{sx},0,{dx},0,0,{sy},{dy},0,0,0,1,0,0,0,0,1"
        event = name_file.parents[1].name
        result = subprocess.run([
            "busctl", "--user", "set-property", "org.kde.KWin",
            f"/org/kde/KWin/InputDevice/{event}", "org.kde.KWin.InputDevice",
            "calibrationMatrix", "s", matrix,
        ])
        if result.returncode:
            # A hotplugged device can appear in sysfs before KWin registers it.
            update.start(500)


def schedule(*_):
    update.start(50)


def watch_screen(screen):
    screen.geometryChanged.connect(schedule)
    screen.virtualGeometryChanged.connect(schedule)
    schedule()


update.timeout.connect(calibrate)
app.screenAdded.connect(watch_screen)
app.screenRemoved.connect(schedule)
devices = QFileSystemWatcher(["/dev/input"])
devices.directoryChanged.connect(schedule)
for screen in app.screens():
    watch_screen(screen)
app.exec()

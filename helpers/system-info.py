"""Collect concise hardware and OS metadata for the About This Computer window."""

import glob
import json
import os
from pathlib import Path
import platform
import re
import socket
import subprocess

PLACEHOLDER_NAMES = {
    "",
    "none",
    "unknown",
    "default string",
    "to be filled by o.e.m.",
    "system product name",
    "system manufacturer",
    "not specified",
}


def read_text(path):
    try:
        return Path(path).read_text(encoding="utf-8", errors="ignore").strip()
    except OSError:
        return ""


def clean_dmi(value):
    val = (value or "").strip()
    return "" if val.lower() in PLACEHOLDER_NAMES else val


def detect_chassis():
    chassis_code = read_text("/sys/class/dmi/id/chassis_type")
    if chassis_code in {"8", "9", "10", "11", "14", "31", "32"}:
        return "laptop"
    if glob.glob("/sys/class/power_supply/BAT*"):
        return "laptop"
    return "desktop"


def detect_device_name(chassis):
    product = clean_dmi(read_text("/sys/class/dmi/id/product_name"))
    vendor = clean_dmi(read_text("/sys/class/dmi/id/sys_vendor"))
    if product:
        if vendor and not product.lower().startswith(vendor.lower().split()[0]):
            return f"{vendor} {product}"
        return product
    return socket.gethostname() or ("Laptop" if chassis == "laptop" else "Desktop")


def detect_cpu():
    model = ""
    cores = 0
    for line in read_text("/proc/cpuinfo").splitlines():
        if line.startswith("model name") and not model:
            model = line.partition(":")[2].strip()
        elif line.startswith("processor"):
            cores += 1
    model = re.sub(r"\s+", " ", model)
    model = re.sub(r"\(R\)|\(TM\)|CPU\s*@.*$|Processor$", "", model).strip()
    model = re.sub(r"\s+\d+-Core\b", "", model, flags=re.I).strip()
    if model and cores > 0:
        return f"{model} ({cores})"
    return model or platform.processor() or platform.machine()


def detect_gpus():
    gpus = []
    try:
        out = subprocess.check_output(["lspci", "-mm"], text=True, stderr=subprocess.DEVNULL, timeout=3)
        for line in out.splitlines():
            if not any(cls in line for cls in ('"VGA compatible controller"', '"3D controller"', '"Display controller"')):
                continue
            fields = re.findall(r'"([^"]*)"', line)
            if len(fields) >= 3:
                vendor, device = fields[1], fields[2]
                vendor = re.sub(r"\[[^\]]*\]", "", vendor)
                vendor = re.sub(r"\bAdvanced Micro Devices\b", "AMD", vendor, flags=re.I)
                vendor = re.sub(r"\b(Corporation|Inc|Ltd|Co)\b\.?", "", vendor, flags=re.I)
                vendor = re.sub(r"[\s,]+", " ", vendor).strip(" .")
                bracket = re.search(r"\[([^\]]+)\]", device)
                short_dev = bracket.group(1) if bracket else re.sub(r"\s*\(rev [^)]+\)", "", device).strip()
                label = f"{vendor} {short_dev}".strip() if vendor and not short_dev.lower().startswith(vendor.lower().split()[0]) else short_dev
                if label and label not in gpus:
                    gpus.append(label)
    except Exception:
        pass
    return "\n".join(gpus) if gpus else ""


def format_memory_size(total_bytes):
    gib = total_bytes / (1024 ** 3)
    if gib >= 1.5:
        return f"{round(gib)} GB"
    return f"{round(total_bytes / (1024 ** 2))} MB"


def detect_memory():
    # Read physical DIMM metadata collected from SMBIOS by systemd-udevd.
    dmi = {}
    for line in read_text("/run/udev/data/+dmi:id").splitlines():
        if line.startswith("E:MEMORY_DEVICE_"):
            key, _, val = line[2:].partition("=")
            dmi[key] = val.strip()

    total_bytes = 0
    speed_mts = ""
    mem_type = ""
    for key, val in sorted(dmi.items()):
        if key.endswith("_SIZE") and val.isdigit():
            size = int(val)
            if size > 0:
                total_bytes += size
                prefix = key[:-5]
                if not speed_mts:
                    cand = dmi.get(f"{prefix}_CONFIGURED_SPEED_MTS") or dmi.get(f"{prefix}_SPEED_MTS", "")
                    if cand.isdigit() and int(cand) > 0:
                        speed_mts = cand
                if not mem_type:
                    cand = dmi.get(f"{prefix}_TYPE", "")
                    if cand and cand.lower() not in PLACEHOLDER_NAMES and cand.lower() != "other":
                        mem_type = cand

    if total_bytes > 0:
        parts = [format_memory_size(total_bytes)]
        if speed_mts:
            parts.append(f"{speed_mts} MHz")
        if mem_type:
            parts.append(mem_type)
        return " ".join(parts)

    for line in read_text("/proc/meminfo").splitlines():
        if line.startswith("MemTotal:"):
            parts = line.split()
            if len(parts) >= 2 and parts[1].isdigit():
                return format_memory_size(int(parts[1]) * 1024)
    return ""


def detect_os():
    pretty = ""
    for line in read_text("/etc/os-release").splitlines():
        if line.startswith("PRETTY_NAME="):
            pretty = line.partition("=")[2].strip().strip('"')
            break
    return pretty or platform.system()


def main():
    chassis = detect_chassis()
    hostname = socket.gethostname()
    arch = platform.machine()
    subtitle = f"{hostname} · {arch}" if hostname else arch
    print(json.dumps({
        "deviceName": detect_device_name(chassis),
        "chassis": chassis,
        "subtitle": subtitle,
        "cpu": detect_cpu(),
        "gpu": detect_gpus(),
        "memory": detect_memory(),
        "os": detect_os(),
        "kernel": platform.release(),
    }))


if __name__ == "__main__":
    main()

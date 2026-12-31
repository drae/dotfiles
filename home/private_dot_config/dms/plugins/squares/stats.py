#!/usr/bin/python3
# Copyright (c) 2026 Paul Owen
# SPDX-License-Identifier: BSD-3-Clause
"""Print the tiles' readings as one JSON object every two seconds. Missing sensors are null."""
import glob
import json
import subprocess
import time

INTERVAL = 2
RAPL = "/sys/class/powercap/intel-rapl:0/energy_uj"


def read(path):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return None


def hwmon(*names):
    """hwmon numbering changes between boots, so look devices up by name."""
    for name in names:
        for path in glob.glob("/sys/class/hwmon/hwmon*"):
            if read(f"{path}/name") == name:
                return path
    return None


def sensor(device, file, divisor):
    raw = read(f"{device}/{file}") if device else None
    return int(raw) / divisor if raw else None


def cpu_times():
    fields = [int(n) for n in read("/proc/stat").split("\n", 1)[0].split()[1:9]]
    return sum(fields), fields[3] + fields[4]


def ram():
    info = dict(line.split(":") for line in read("/proc/meminfo").splitlines())
    total, free = (int(info[key].split()[0]) for key in ("MemTotal", "MemAvailable"))
    return 100 * (total - free) / total


def energy():
    # Root-only by default; /etc/udev/rules.d/99-cpu-power.rules lets the wheel group read it.
    raw = read(RAPL)
    return (int(raw), time.monotonic()) if raw else None


def gpu():
    fields = "utilization.gpu,temperature.gpu,power.draw"
    try:
        out = subprocess.run(["nvidia-smi", f"--query-gpu={fields}", "--format=csv,noheader,nounits"],
                             capture_output=True, text=True, timeout=5, check=True).stdout
    except (OSError, subprocess.SubprocessError):
        return [None] * 3
    values = []
    for field in out.splitlines()[0].split(","):
        try:
            values.append(float(field))
        except ValueError:
            values.append(None)
    return values


def main():
    times, power = cpu_times(), energy()
    while True:
        time.sleep(INTERVAL)
        cpu, pump = hwmon("coretemp", "k10temp"), hwmon("d5next")
        now, joules = cpu_times(), energy()
        busy = now[0] - times[0]
        watts = None
        if power and joules and joules[0] >= power[0]:  # the counter wraps
            watts = (joules[0] - power[0]) / 1e6 / (joules[1] - power[1])
        load, temp, draw = gpu()
        print(json.dumps({
            "cpu": 100 * (1 - (now[1] - times[1]) / busy) if busy else None,
            "ram": ram(),
            "cpu_temp": sensor(cpu, "temp1_input", 1000),
            "cpu_power": watts,
            "gpu": load,
            "gpu_temp": temp,
            "gpu_power": draw,
            "coolant": sensor(pump, "temp1_input", 1000),
            "pump_power": sensor(pump, "power1_input", 1e6),
        }))
        times, power = now, joules


if __name__ == "__main__":
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        pass

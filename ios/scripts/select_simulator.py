#!/usr/bin/env python3
"""Pick a bootable iPhone simulator UDID from the installed runtimes."""

import json
import subprocess
import sys


PREFERRED_NAMES = ("iPhone 16", "iPhone 15", "iPhone 14")


def main() -> int:
    raw = subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "-j"]
    )
    data = json.loads(raw)

    candidates = []
    for runtime, devices in data.get("devices", {}).items():
        if "iOS" not in runtime:
            continue
        for device in devices:
            if device.get("isAvailable") is False:
                continue
            name = device.get("name", "")
            if name.startswith("iPhone"):
                candidates.append((name, device["udid"]))

    for preferred in PREFERRED_NAMES:
        for name, udid in candidates:
            if name == preferred:
                print(udid)
                return 0

    if not candidates:
        print("No available iPhone simulator found", file=sys.stderr)
        return 1

    print(candidates[0][1])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

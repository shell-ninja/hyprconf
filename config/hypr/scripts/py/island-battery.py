#!/usr/bin/env python3
"""
island-battery.py — Laptop battery state detector for Quickshell Dynamic Island.
Provides JSON battery percentage, charging state, and power supply status.
Supports sysfs (/sys/class/power_supply/BAT*), upower fallback, and cache mocking for desktop testing.
"""

import sys
import os
import glob
import subprocess
import json
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
MOCK_FILE_1 = HOME / ".hyprconf" / "hypr" / ".cache" / "mock_battery.json"
MOCK_FILE_2 = HOME / ".local" / "share" / "hyprconf" / ".cache" / "mock_battery.json"
MOCK_FILES = [MOCK_FILE_1, MOCK_FILE_2]

def _read_str(path):
    try:
        with open(path, "r", encoding="utf-8") as f:
            return f.read().strip()
    except Exception:
        return ""


def _read_float(path):
    s = _read_str(path)
    if not s:
        return None
    try:
        return float(s)
    except Exception:
        return None


def _is_laptop_chassis():
    chassis = _read_str("/sys/class/dmi/id/chassis_type")
    return chassis in {"8", "9", "10", "11", "14", "30", "31", "32"}


def set_mock(has_battery, percent, status, is_charging):
    pct = max(0.0, min(100.0, float(percent)))
    data = {
        "has_battery": has_battery,
        "is_laptop": bool(has_battery),
        "percent": round(pct, 2),
        "status": status,
        "is_charging": bool(is_charging),
        "precise": True,
        "has_sysfs": False,
    }
    for mf in MOCK_FILES:
        try:
            mf.parent.mkdir(parents=True, exist_ok=True)
            with open(mf, "w", encoding="utf-8") as f:
                json.dump(data, f, indent=2)
        except Exception:
            pass
    print(f"Mock battery set: {data['percent']}% ({data['status']})")
    return data

def clear_mock():
    removed = False
    for mf in MOCK_FILES:
        if mf.exists():
            try:
                mf.unlink()
                removed = True
            except Exception:
                pass
    if removed:
        print("Mock battery removed. Live desktop/system mode active.")
    else:
        print("No mock battery active.")

def get_battery_info():
    # 1. Check for mock file for testing/development
    for mf in MOCK_FILES:
        if mf.exists():
            try:
                with open(mf, "r", encoding="utf-8") as f:
                    data = json.load(f)
                    if "has_battery" in data:
                        return data
            except Exception:
                pass

    is_laptop = _is_laptop_chassis()

    # 2. Check sysfs (/sys/class/power_supply/) for system batteries (skip peripherals with scope=Device)
    bat_dirs = []
    for ps in sorted(glob.glob("/sys/class/power_supply/*")):
        ps_type = _read_str(os.path.join(ps, "type")).lower()
        ps_scope = _read_str(os.path.join(ps, "scope")).lower()
        if ps_type == "battery" and ps_scope != "device":
            bat_dirs.append(ps)

    if bat_dirs:
        energy_now_sum = 0.0
        energy_full_sum = 0.0
        charge_now_sum = 0.0
        charge_full_sum = 0.0
        cap_values = []
        statuses = []

        for bd in bat_dirs:
            st = _read_str(os.path.join(bd, "status"))
            if st:
                statuses.append(st)

            e_now = _read_float(os.path.join(bd, "energy_now"))
            e_full = _read_float(os.path.join(bd, "energy_full"))
            if not e_full or e_full <= 0:
                e_full = _read_float(os.path.join(bd, "energy_full_design"))
            if e_now is not None and e_full is not None and e_full > 0:
                energy_now_sum += max(0.0, e_now)
                energy_full_sum += e_full

            c_now = _read_float(os.path.join(bd, "charge_now"))
            c_full = _read_float(os.path.join(bd, "charge_full"))
            if not c_full or c_full <= 0:
                c_full = _read_float(os.path.join(bd, "charge_full_design"))
            if c_now is not None and c_full is not None and c_full > 0:
                charge_now_sum += max(0.0, c_now)
                charge_full_sum += c_full

            cap = _read_float(os.path.join(bd, "capacity"))
            if cap is not None:
                cap_values.append(max(0.0, min(100.0, cap)))

        pct = None
        precise = False
        if energy_full_sum > 0:
            pct = (energy_now_sum / energy_full_sum) * 100.0
            precise = True
        elif charge_full_sum > 0:
            pct = (charge_now_sum / charge_full_sum) * 100.0
            precise = True
        elif cap_values:
            pct = sum(cap_values) / len(cap_values)

        if pct is not None:
            pct = round(max(0.0, min(100.0, pct)), 2)
            status = "Discharging"
            for st in statuses:
                sl = st.lower()
                if "charging" in sl and "dis" not in sl and "not" not in sl:
                    status = st
                    break
            else:
                if statuses:
                    status = statuses[0]
            sl = status.lower()
            is_charging = "charging" in sl and "dis" not in sl and "not" not in sl
            return {
                "has_battery": True,
                "is_laptop": True,
                "percent": pct,
                "status": status,
                "is_charging": is_charging,
                "precise": precise,
                "has_sysfs": True,
            }

    # 3. Check upower CLI fallback
    try:
        env = os.environ.copy()
        if "XDG_RUNTIME_DIR" not in env:
            env["XDG_RUNTIME_DIR"] = f"/run/user/{os.getuid()}"
        out = subprocess.check_output(["upower", "-e"], text=True, stderr=subprocess.DEVNULL, env=env)
        for line in out.splitlines():
            dev_path = line.strip()
            low = dev_path.lower()
            if "battery" in low and not any(k in low for k in ("mouse", "keyboard", "headset", "gaming", "phone")):
                info = subprocess.check_output(["upower", "-i", dev_path], text=True, stderr=subprocess.DEVNULL, env=env)
                pct = None
                status = "Discharging"
                power_supply = True
                for l in info.splitlines():
                    if "power supply:" in l:
                        power_supply = ("yes" in l.split(":", 1)[1].lower())
                    elif "percentage:" in l:
                        pct = float(l.split(":", 1)[1].replace("%", "").strip())
                    elif "state:" in l:
                        status = l.split(":", 1)[1].strip().capitalize()
                if pct is not None and power_supply:
                    pct = round(max(0.0, min(100.0, pct)), 2)
                    sl = status.lower()
                    is_charging = "charging" in sl and "dis" not in sl and "not" not in sl
                    return {
                        "has_battery": True,
                        "is_laptop": True,
                        "percent": pct,
                        "status": status,
                        "is_charging": is_charging,
                        "precise": True,
                        "has_sysfs": False,
                    }
    except Exception:
        pass

    return {
        "has_battery": False,
        "is_laptop": is_laptop,
        "percent": -1,
        "status": "None",
        "is_charging": False,
        "precise": False,
        "has_sysfs": False,
    }

if __name__ == "__main__":
    args = sys.argv[1:]
    if args:
        cmd = args[0]
        if cmd in ("--mock-charging", "-c"):
            pct = float(args[1]) if len(args) > 1 else 88.0
            set_mock(True, pct, "Charging", True)
            sys.exit(0)
        elif cmd in ("--mock-discharging", "-d"):
            pct = float(args[1]) if len(args) > 1 else 65.0
            set_mock(True, pct, "Discharging", False)
            sys.exit(0)
        elif cmd in ("--mock-critical", "-cr"):
            pct = float(args[1]) if len(args) > 1 else 12.0
            set_mock(True, pct, "Discharging", False)
            sys.exit(0)
        elif cmd in ("--mock-clear", "--clear", "-x", "off"):
            clear_mock()
            sys.exit(0)
        elif cmd in ("--help", "-h"):
            print("Usage: island-battery.py [OPTIONS]")
            print("  (no args)             Print current JSON status")
            print("  --mock-charging [pct] Set mock charging battery (default 88%)")
            print("  --mock-discharging [pct] Set mock discharging battery (default 65%)")
            print("  --mock-critical [pct] Set mock critical battery (default 12%)")
            print("  --mock-clear          Remove mock and return to real detection")
            sys.exit(0)

    result = get_battery_info()
    sys.stdout.write(json.dumps(result) + "\n")
    sys.stdout.flush()

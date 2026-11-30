#!/usr/bin/env python3
"""
nightlight-manager.py — Dynamic Island & Quickshell Night Light Manager
Supports 2 schedule options:
  1) auto: Astronomical sunset/sunrise based on system timezone & weather cache.
  2) manual: User-defined manual time window (e.g. 20:00 - 07:00).
Also supports manual forced ON and OFF, customizable color temperature, and background daemon.
"""

import sys
import os
import json
import time
import math
import datetime
import subprocess
import signal

CONFIG_PATH = os.path.expanduser("~/.local/share/hyprconf/nightlight.json")
LEGACY_STATE_PATH = os.path.expanduser("~/.hyprconf/hypr/.cache/nightlight_state.json")
WEATHER_CACHE_PATH = os.path.expanduser("~/.hyprconf/hypr/.cache/weather_cache.json")
PID_FILE = "/tmp/hyprsunset_scheduler.pid"

DEFAULT_CONFIG = {
    "enabled": False,
    "schedule_type": "auto",  # "auto" or "manual"
    "manual_start": "20:00",
    "manual_end": "07:00",
    "temperature": 4500
}

def load_config():
    if os.path.exists(CONFIG_PATH):
        try:
            with open(CONFIG_PATH, "r", encoding="utf-8") as f:
                data = json.load(f)
                res = DEFAULT_CONFIG.copy()
                res.update(data)
                return res
        except Exception:
            pass
    return DEFAULT_CONFIG.copy()

def save_config(cfg):
    try:
        os.makedirs(os.path.dirname(CONFIG_PATH), exist_ok=True)
        with open(CONFIG_PATH, "w", encoding="utf-8") as f:
            json.dump(cfg, f, indent=2)
        # Sync legacy file for backward compatibility
        os.makedirs(os.path.dirname(LEGACY_STATE_PATH), exist_ok=True)
        with open(LEGACY_STATE_PATH, "w", encoding="utf-8") as f:
            legacy_mode = "off"
            if cfg.get("enabled"):
                legacy_mode = cfg.get("schedule_type", "auto")
            json.dump({"mode": legacy_mode}, f, indent=2)
    except Exception as e:
        print(f"[nightlight] Error saving config: {e}", file=sys.stderr)

def get_solar_info():
    tz_offset = -time.timezone if (time.localtime().tm_isdst == 0) else -time.altzone
    tz_hours = tz_offset / 3600.0
    tz_name = time.strftime("%Z") or f"+{int(tz_hours):02d}:00"

    sunrise_str, sunset_str = "", ""
    sunrise_min, sunset_min = 360, 1080  # Default fallback: 06:00, 18:00

    # 1. Try weather_cache.json
    if os.path.exists(WEATHER_CACHE_PATH):
        try:
            with open(WEATHER_CACHE_PATH, "r", encoding="utf-8") as f:
                w = json.load(f)
            r = w.get("sunrise", "")
            s = w.get("sunset", "")
            if r and s:
                dt_rise = datetime.datetime.strptime(r.strip(), "%I:%M %p")
                dt_set = datetime.datetime.strptime(s.strip(), "%I:%M %p")
                sunrise_min = dt_rise.hour * 60 + dt_rise.minute
                sunset_min = dt_set.hour * 60 + dt_set.minute
                sunrise_str = r.strip()
                sunset_str = s.strip()
        except Exception:
            pass

    # 2. Astronomical fallback calculation based on latitude & timezone offset
    if not sunrise_str or not sunset_str:
        now = datetime.datetime.now()
        doy = now.timetuple().tm_yday
        lat = 25.0
        lon = tz_hours * 15.0
        dec = -23.44 * math.cos(math.radians((360.0 / 365.0) * (doy + 10)))
        cos_omega = max(-1.0, min(1.0, -math.tan(math.radians(lat)) * math.tan(math.radians(dec))))
        omega = math.degrees(math.acos(cos_omega))
        noon_min = 12 * 60 - (lon - tz_hours * 15.0) * 4
        sunrise_min = int(noon_min - (omega / 15.0) * 60)
        sunset_min = int(noon_min + (omega / 15.0) * 60)
        sunrise_str = f"{sunrise_min // 60:02d}:{sunrise_min % 60:02d} AM"
        s_h = sunset_min // 60
        s_m = sunset_min % 60
        if s_h >= 12:
            sunset_str = f"{(s_h - 12) if s_h > 12 else 12:02d}:{s_m:02d} PM"
        else:
            sunset_str = f"{s_h:02d}:{s_m:02d} AM"

    now = datetime.datetime.now()
    cur_min = now.hour * 60 + now.minute
    is_night = (cur_min >= sunset_min or cur_min < sunrise_min)

    return {
        "sunrise": sunrise_str,
        "sunset": sunset_str,
        "sunrise_min": sunrise_min,
        "sunset_min": sunset_min,
        "cur_min": cur_min,
        "is_night": is_night,
        "tz_hours": tz_hours,
        "tz_name": tz_name
    }

def is_night_manual(start_str, end_str):
    try:
        parts_start = [int(x) for x in start_str.split(":")]
        parts_end = [int(x) for x in end_str.split(":")]
        start_min = parts_start[0] * 60 + parts_start[1]
        end_min = parts_end[0] * 60 + parts_end[1]

        now = datetime.datetime.now()
        cur_min = now.hour * 60 + now.minute

        if start_min <= end_min:
            return start_min <= cur_min < end_min
        else:
            # Cross-midnight window (e.g. 20:00 to 07:00)
            return cur_min >= start_min or cur_min < end_min
    except Exception:
        return False

def is_hyprsunset_running():
    try:
        res = subprocess.run(["pgrep", "-x", "hyprsunset"], stdout=subprocess.DEVNULL)
        return res.returncode == 0
    except Exception:
        return False

def kill_hyprsunset():
    try:
        subprocess.run(["pkill", "-x", "hyprsunset"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        # Wait up to 500ms for hyprsunset to cleanly terminate and release CTM interface
        for _ in range(12):
            res = subprocess.run(["pgrep", "-x", "hyprsunset"], stdout=subprocess.DEVNULL)
            if res.returncode != 0:
                break
            time.sleep(0.04)
    except Exception:
        pass

def start_hyprsunset(temperature):
    # Clamp temperature between 2000K and 6500K
    temp = max(2000, min(6500, int(temperature or 4500)))
    kill_hyprsunset()
    try:
        subprocess.Popen(
            ["hyprsunset", "-t", str(temp)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True
        )
    except Exception as e:
        print(f"[nightlight] Error launching hyprsunset: {e}", file=sys.stderr)

def should_be_active(cfg):
    if not cfg.get("enabled", False):
        return False
    st = cfg.get("schedule_type", "auto")
    if st == "auto":
        solar = get_solar_info()
        return solar["is_night"]
    elif st == "manual":
        return is_night_manual(cfg.get("manual_start", "20:00"), cfg.get("manual_end", "07:00"))
    elif st in ("on", "always"):
        return True
    return False

def apply_current_state(cfg=None, force=False):
    if cfg is None:
        cfg = load_config()
    target_active = should_be_active(cfg)
    running = is_hyprsunset_running()
    temp = cfg.get("temperature", 4500)

    if target_active:
        if not running or force:
            start_hyprsunset(temp)
    else:
        if running:
            kill_hyprsunset()

def start_daemon_if_needed(cfg=None):
    if cfg is None:
        cfg = load_config()
    # Check if daemon is already running
    if os.path.exists(PID_FILE):
        try:
            with open(PID_FILE, "r") as f:
                old_pid = int(f.read().strip())
            os.kill(old_pid, 0)
            # Daemon already alive
            return
        except Exception:
            pass

    # Launch daemon detached
    script_path = os.path.abspath(__file__)
    subprocess.Popen(
        [sys.executable, script_path, "--daemon"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True
    )

def stop_daemon():
    if os.path.exists(PID_FILE):
        try:
            with open(PID_FILE, "r") as f:
                pid = int(f.read().strip())
            os.kill(pid, signal.SIGTERM)
        except Exception:
            pass
        try:
            os.remove(PID_FILE)
        except Exception:
            pass
    try:
        subprocess.run(["pkill", "-f", "nightlight-manager.py --daemon"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def run_daemon():
    # Write PID
    try:
        with open(PID_FILE, "w") as f:
            f.write(str(os.getpid()))
    except Exception:
        pass

    def _sig_handler(signum, frame):
        kill_hyprsunset()
        if os.path.exists(PID_FILE):
            try:
                os.remove(PID_FILE)
            except Exception:
                pass
        sys.exit(0)

    signal.signal(signal.SIGTERM, _sig_handler)
    signal.signal(signal.SIGINT, _sig_handler)

    while True:
        try:
            cfg = load_config()
            if not cfg.get("enabled", False):
                kill_hyprsunset()
                break
            apply_current_state(cfg)
        except Exception as e:
            print(f"[nightlight daemon] Error: {e}", file=sys.stderr)
        time.sleep(20)

    if os.path.exists(PID_FILE):
        try:
            os.remove(PID_FILE)
        except Exception:
            pass

def broadcast_osd(active, label, sub=""):
    val = "1" if active else "0"
    for comp in ["bar", "island"]:
        try:
            subprocess.Popen(
                ["qs", "ipc", "-c", comp, "call", comp, "showOsd", "nightlight", val, label, "moon", sub],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL
            )
        except Exception:
            pass

def get_detailed_status():
    cfg = load_config()
    solar = get_solar_info()
    running = is_hyprsunset_running()
    active = should_be_active(cfg)
    return {
        "enabled": cfg.get("enabled", False),
        "schedule_type": cfg.get("schedule_type", "auto"),
        "manual_start": cfg.get("manual_start", "20:00"),
        "manual_end": cfg.get("manual_end", "07:00"),
        "temperature": cfg.get("temperature", 4500),
        "running": running,
        "should_be_active": active,
        "solar": solar
    }

def main():
    args = sys.argv[1:]
    cmd = args[0] if args else "get"

    if cmd == "--daemon":
        run_daemon()
        return

    if cmd in ("get", "status"):
        if "--json" in args or cmd == "status":
            print(json.dumps(get_detailed_status(), indent=2))
        else:
            cfg = load_config()
            if not cfg.get("enabled", False):
                print("off")
            else:
                st = cfg.get("schedule_type", "auto")
                if st in ("auto", "manual", "scheduled"):
                    print("scheduled")
                else:
                    print("on")
        return

    if cmd == "solar":
        print(json.dumps(get_solar_info(), indent=2))
        return

    if cmd == "toggle":
        cfg = load_config()
        new_enabled = not cfg.get("enabled", False)
        cfg["enabled"] = new_enabled
        if "schedule_type" not in cfg:
            cfg["schedule_type"] = "auto"
        save_config(cfg)
        apply_current_state(cfg, force=True)
        if new_enabled:
            start_daemon_if_needed(cfg)
            active = should_be_active(cfg)
            lbl = "Warm" if cfg.get("schedule_type") == "on" else ("Auto (Solar)" if cfg.get("schedule_type") == "auto" else "Manual Schedule")
            sub = f"Night Light Active ({cfg.get('temperature', 4500)}K)" if active else "Daytime Off (Scheduled)"
            broadcast_osd(active, lbl, sub)
            print("scheduled" if cfg.get("schedule_type") in ("auto", "manual") else "on")
        else:
            stop_daemon()
            kill_hyprsunset()
            broadcast_osd(False, "Off", "Night Light Disabled")
            print("off")
        return

    if cmd == "set":
        target = args[1] if len(args) > 1 else "toggle"
        if target == "toggle":
            # Handled by toggle logic
            args = ["toggle"]
            main()
            return
        cfg = load_config()
        if target == "off":
            cfg["enabled"] = False
            save_config(cfg)
            stop_daemon()
            kill_hyprsunset()
            broadcast_osd(False, "Off", "Night Light Disabled")
            print("off")
        elif target in ("auto", "scheduled"):
            cfg["enabled"] = True
            cfg["schedule_type"] = "auto"
            save_config(cfg)
            apply_current_state(cfg, force=True)
            start_daemon_if_needed(cfg)
            active = should_be_active(cfg)
            broadcast_osd(active, "Auto (Solar)", f"Sunset to Sunrise ({cfg.get('temperature', 4500)}K)" if active else "Daytime Off (Scheduled)")
            print("scheduled")
        elif target == "manual":
            cfg["enabled"] = True
            cfg["schedule_type"] = "manual"
            save_config(cfg)
            apply_current_state(cfg, force=True)
            start_daemon_if_needed(cfg)
            active = should_be_active(cfg)
            broadcast_osd(active, "Manual Schedule", f"{cfg.get('manual_start', '20:00')} - {cfg.get('manual_end', '07:00')}" if active else "Outside Active Hours")
            print("scheduled")
        elif target == "on":
            cfg["enabled"] = True
            cfg["schedule_type"] = "on"
            save_config(cfg)
            start_hyprsunset(cfg.get("temperature", 4500))
            broadcast_osd(True, f"Warm ({cfg.get('temperature', 4500)}K)", "Night Light Always On")
            print("on")
        return

    if cmd == "config":
        cfg = load_config()
        i = 1
        while i < len(args):
            k = args[i]
            v = args[i+1] if i + 1 < len(args) else None
            if k in ("--schedule", "--schedule-type", "-s") and v:
                if v in ("auto", "manual", "on"):
                    cfg["schedule_type"] = v
                i += 2
            elif k in ("--start", "-start") and v:
                cfg["manual_start"] = v
                i += 2
            elif k in ("--end", "-end") and v:
                cfg["manual_end"] = v
                i += 2
            elif k in ("--temp", "--temperature", "-t") and v:
                try:
                    cfg["temperature"] = int(v)
                except ValueError:
                    pass
                i += 2
            elif k in ("--enabled", "-e") and v:
                cfg["enabled"] = (v.lower() in ("true", "1", "yes", "on"))
                i += 2
            else:
                i += 1

        save_config(cfg)
        apply_current_state(cfg, force=True)
        if cfg.get("enabled"):
            start_daemon_if_needed(cfg)
        else:
            stop_daemon()
            kill_hyprsunset()
        print(json.dumps(get_detailed_status(), indent=2))
        return

    print("Usage: nightlight-manager.py {get|status|solar|toggle|set <auto|manual|on|off>|config ...}")

if __name__ == "__main__":
    main()

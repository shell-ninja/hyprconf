#!/usr/bin/env python3
"""
caffeine-manager.py — Dynamic Island & Quickshell Idle Inhibitor Manager
Controls hypridle inactivity suspension, timed awake sessions, and idle timeout policies.
"""

import sys
import os
import json
import time
import math
import subprocess
import signal

CONFIG_PATH = os.path.expanduser("~/.local/share/hyprconf/caffeine.json")
HYPRIDLE_CONF_PATH = os.path.expanduser("~/.hyprconf/hypr/hypridle.conf")
PID_FILE = "/tmp/caffeine_timer.pid"

DEFAULT_CONFIG = {
    "active": False,
    "timer_duration": 30,        # Default timer in minutes (0 = indefinite)
    "expires_at": 0,             # Unix timestamp when current timed session expires
    "screen_off_timeout": 300,   # Seconds before display sleeps (default 5 min)
    "suspend_timeout": 1800      # Seconds before machine suspends (default 30 min)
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
    except Exception as e:
        print(f"[caffeine] Error saving config: {e}", file=sys.stderr)

def is_hypridle_running():
    try:
        res = subprocess.run(["pgrep", "-x", "hypridle"], stdout=subprocess.DEVNULL)
        return res.returncode == 0
    except Exception:
        return False

def kill_hypridle():
    try:
        subprocess.run(["pkill", "-x", "hypridle"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def start_hypridle():
    if not is_hypridle_running():
        try:
            subprocess.Popen(
                ["hypridle", "-q"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True
            )
        except Exception as e:
            print(f"[caffeine] Error launching hypridle: {e}", file=sys.stderr)

def stop_timer_daemon():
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
        subprocess.run(["pkill", "-f", "caffeine-manager.py --daemon"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except Exception:
        pass

def start_timer_daemon():
    stop_timer_daemon()
    script_path = os.path.abspath(__file__)
    subprocess.Popen(
        [sys.executable, script_path, "--daemon"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True
    )

def run_timer_daemon():
    try:
        with open(PID_FILE, "w") as f:
            f.write(str(os.getpid()))
    except Exception:
        pass

    def _sig_handler(signum, frame):
        if os.path.exists(PID_FILE):
            try:
                os.remove(PID_FILE)
            except Exception:
                pass
        sys.exit(0)

    signal.signal(signal.SIGTERM, _sig_handler)
    signal.signal(signal.SIGINT, _sig_handler)

    while True:
        cfg = load_config()
        if not cfg.get("active", False):
            break
        expires_at = cfg.get("expires_at", 0)
        if expires_at <= 0:
            # Indefinite session, daemon can exit; caffeine stays on
            break
        remaining = expires_at - time.time()
        if remaining <= 0:
            # Timer expired! Turn caffeine OFF and resume idle
            cfg["active"] = False
            cfg["expires_at"] = 0
            save_config(cfg)
            start_hypridle()
            broadcast_osd(False, "Expired", "Idle Inhibitor Timer Finished")
            break
        time.sleep(min(5, max(1, remaining)))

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
                ["qs", "ipc", "-c", comp, "call", comp, "showOsd", "caffeine", val, label, "coffee", sub],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL
            )
        except Exception:
            pass

def update_hypridle_conf(screen_off_sec, suspend_sec):
    conf_lines = [
        "# hypridle.conf — Dynamic Island & Hyprland Idle Daemon Configuration",
        "",
        "general {",
        "    lock_cmd = $HOME/.hyprconf/hypr/scripts/sh/qs-lock.sh",
        "    before_sleep_cmd = loginctl lock-session",
        "    after_sleep_cmd = hyprctl dispatch dpms on",
        "    ignore_dbus_inhibit = false",
        "}",
        ""
    ]

    # Screen Off Listener
    if screen_off_sec > 0:
        conf_lines.extend([
            f"# {screen_off_sec // 60} minutes: Turn off display",
            "listener {",
            f"    timeout = {screen_off_sec}",
            "    on-timeout = hyprctl dispatch dpms off",
            "    on-resume = hyprctl dispatch dpms on",
            "}",
            ""
        ])

    # Machine Suspend Listener
    if suspend_sec > 0:
        conf_lines.extend([
            f"# {suspend_sec // 60} minutes: Suspend machine",
            "listener {",
            f"    timeout = {suspend_sec}",
            "    on-timeout = systemctl suspend",
            "}",
            ""
        ])

    try:
        os.makedirs(os.path.dirname(HYPRIDLE_CONF_PATH), exist_ok=True)
        with open(HYPRIDLE_CONF_PATH, "w", encoding="utf-8") as f:
            f.write("\n".join(conf_lines) + "\n")
    except Exception as e:
        print(f"[caffeine] Error updating hypridle.conf: {e}", file=sys.stderr)

    # If hypridle is running, restart it to re-read config
    if is_hypridle_running():
        kill_hypridle()
        time.sleep(0.1)
        start_hypridle()

def set_caffeine(active, duration_minutes=None):
    cfg = load_config()
    cfg["active"] = active

    if active:
        # Determine duration
        if duration_minutes is not None:
            dur = max(0, int(duration_minutes))
            cfg["timer_duration"] = dur
        else:
            dur = cfg.get("timer_duration", 0)

        if dur > 0:
            cfg["expires_at"] = time.time() + (dur * 60)
            start_timer_daemon()
            sub = f"Screen Awake for {dur}m"
        else:
            cfg["expires_at"] = 0
            stop_timer_daemon()
            sub = "Screen Inactivity Suspended (Indefinite)"

        kill_hypridle()
        broadcast_osd(True, "Awake", sub)
    else:
        cfg["expires_at"] = 0
        stop_timer_daemon()
        start_hypridle()
        broadcast_osd(False, "Normal", "Idle Inhibitor Disabled")

    save_config(cfg)

def get_status():
    cfg = load_config()
    idle_running = is_hypridle_running()
    # Active if hypridle is NOT running or if cfg.active is True
    is_active = cfg.get("active", False) or (not idle_running)
    expires_at = cfg.get("expires_at", 0)
    now = time.time()
    remaining = max(0, int(expires_at - now)) if (expires_at > 0 and is_active) else 0

    return {
        "active": is_active,
        "timer_duration": cfg.get("timer_duration", 30),
        "expires_at": expires_at,
        "remaining_seconds": remaining,
        "remaining_minutes": int(math.ceil(remaining / 60.0)) if remaining > 0 else 0,
        "screen_off_timeout": cfg.get("screen_off_timeout", 300),
        "suspend_timeout": cfg.get("suspend_timeout", 1800),
        "hypridle_running": idle_running
    }

def main():
    args = sys.argv[1:]
    cmd = args[0] if args else "get"

    if cmd == "--daemon":
        run_timer_daemon()
        return

    if cmd in ("get", "status"):
        if "--json" in args or cmd == "status":
            print(json.dumps(get_status(), indent=2))
        else:
            st = get_status()
            print("on" if st["active"] else "off")
        return

    if cmd in ("on", "--on", "enable"):
        dur = None
        if len(args) > 1:
            try:
                dur = int(args[1])
            except ValueError:
                pass
        set_caffeine(True, dur)
        print("on")
        return

    if cmd in ("off", "--off", "disable"):
        set_caffeine(False)
        print("off")
        return

    if cmd in ("toggle", "--toggle"):
        st = get_status()
        new_active = not st["active"]
        set_caffeine(new_active)
        print("on" if new_active else "off")
        return

    if cmd == "set":
        target = args[1] if len(args) > 1 else "off"
        dur = None
        if len(args) > 2:
            try:
                dur = int(args[2])
            except ValueError:
                pass
        set_caffeine(target.lower() in ("on", "1", "true", "enable"), dur)
        print("on" if target.lower() in ("on", "1", "true", "enable") else "off")
        return

    if cmd == "timer":
        dur = 30
        if len(args) > 1:
            try:
                dur = int(args[1])
            except ValueError:
                pass
        set_caffeine(True, dur)
        print(f"on {dur}m")
        return

    if cmd == "set-idle-timeouts":
        screen_off = int(args[1]) if len(args) > 1 else 300
        suspend = int(args[2]) if len(args) > 2 else 1800
        cfg = load_config()
        cfg["screen_off_timeout"] = screen_off
        cfg["suspend_timeout"] = suspend
        save_config(cfg)
        update_hypridle_conf(screen_off, suspend)
        print(json.dumps(get_status(), indent=2))
        return

    if cmd == "config":
        cfg = load_config()
        i = 1
        rebuild_conf = False
        while i < len(args):
            k = args[i]
            v = args[i+1] if i + 1 < len(args) else None
            if k in ("--timer", "--duration", "-d") and v:
                try:
                    cfg["timer_duration"] = int(v)
                except ValueError:
                    pass
                i += 2
            elif k in ("--screen-off", "-s") and v:
                try:
                    cfg["screen_off_timeout"] = int(v)
                    rebuild_conf = True
                except ValueError:
                    pass
                i += 2
            elif k in ("--suspend", "-u") and v:
                try:
                    cfg["suspend_timeout"] = int(v)
                    rebuild_conf = True
                except ValueError:
                    pass
                i += 2
            elif k in ("--active", "-a") and v:
                cfg["active"] = (v.lower() in ("true", "1", "yes", "on"))
                i += 2
            else:
                i += 1

        save_config(cfg)
        if rebuild_conf:
            update_hypridle_conf(cfg.get("screen_off_timeout", 300), cfg.get("suspend_timeout", 1800))
        print(json.dumps(get_status(), indent=2))
        return

    print("Usage: caffeine-manager.py {get|status|on [mins]|off|toggle|timer <mins>|set-idle-timeouts <screen_off_s> <suspend_s>|config ...}")

if __name__ == "__main__":
    main()

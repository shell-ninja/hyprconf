#!/usr/bin/env python3
import json
import os
import shutil
import sys
import time
import glob
import subprocess

def get_system_stats():
    # 1. System Uptime
    uptime_str = "0m"
    try:
        with open("/proc/uptime", "r") as f:
            sec = float(f.readline().split()[0])
            hrs = int(sec // 3600)
            mins = int((sec % 3600) // 60)
            uptime_str = f"{hrs}h {mins}m" if hrs > 0 else f"{mins}m"
    except Exception:
        pass

    # 2. RAM Usage
    ram_total = 0
    ram_avail = 0
    try:
        with open("/proc/meminfo", "r") as f:
            for line in f:
                parts = line.split()
                if parts[0] == "MemTotal:":
                    ram_total = int(parts[1]) * 1024
                elif parts[0] == "MemAvailable:":
                    ram_avail = int(parts[1]) * 1024
    except Exception:
        pass
    ram_used = max(0, ram_total - ram_avail)
    ram_pct = int(round((ram_used / ram_total) * 100)) if ram_total else 0

    # 3. CPU Load (Instantaneous utilization via /proc/stat delta)
    cpu_pct = 0
    try:
        import time
        cache_file = "/tmp/.sys_stats_cpu_cache"
        now = time.time()
        with open("/proc/stat", "r") as f:
            fields = [float(x) for x in f.readline().split()[1:8]]
            curr_idle = fields[3] + fields[4]
            curr_total = sum(fields)

        calculated = False
        if os.path.exists(cache_file):
            try:
                with open(cache_file, "r") as cf:
                    prev_t, prev_i, prev_tot = [float(x) for x in cf.read().split()]
                dt = now - prev_t
                if 0.1 <= dt <= 8.0:
                    d_idle = curr_idle - prev_i
                    d_total = curr_total - prev_tot
                    if d_total > 0:
                        cpu_pct = int(round(max(0.0, min(100.0, (1.0 - (d_idle / d_total)) * 100.0))))
                        calculated = True
            except Exception:
                pass

        if not calculated:
            time.sleep(0.05)
            with open("/proc/stat", "r") as f:
                fields2 = [float(x) for x in f.readline().split()[1:8]]
                idle2 = fields2[3] + fields2[4]
                tot2 = sum(fields2)
            d_i = idle2 - curr_idle
            d_t = tot2 - curr_total
            if d_t > 0:
                cpu_pct = int(round(max(0.0, min(100.0, (1.0 - (d_i / d_t)) * 100.0))))

        try:
            with open(cache_file, "w") as cf:
                cf.write(f"{now} {curr_idle} {curr_total}")
        except Exception:
            pass
    except Exception:
        try:
            load1, _, _ = os.getloadavg()
            cores = os.cpu_count() or 1
            cpu_pct = min(100, max(0, int(round((load1 / cores) * 100))))
        except Exception:
            pass

    # 4. Usable Disk Space (Root / partition)
    disk_total = 0
    disk_used = 0
    disk_free = 0
    try:
        total_d, used_d, free_d = shutil.disk_usage("/")
        disk_total = total_d
        disk_used = used_d
        disk_free = free_d
    except Exception:
        pass
    disk_free_pct = int(round((disk_free / disk_total) * 100)) if disk_total else 0

    # 5. GPU Utilization
    gpu_pct = 0
    try:
        # NVIDIA
        import subprocess
        out = subprocess.check_output(['nvidia-smi', '--query-gpu=utilization.gpu', '--format=csv,noheader,nounits'], stderr=subprocess.DEVNULL)
        gpu_pct = int(out.decode().strip().split()[0])
    except Exception:
        # AMD
        import glob
        found_amd = False
        for p in glob.glob('/sys/class/drm/card*/device/gpu_busy_percent'):
            try:
                gpu_pct = int(open(p).read().strip())
                found_amd = True
                break
            except Exception:
                pass
        # Intel
        if not found_amd:
            for card in glob.glob('/sys/class/drm/card*'):
                rc6_paths = glob.glob(os.path.join(card, 'gt/gt0/rc6_residency_ms')) or \
                            glob.glob(os.path.join(card, 'power/rc6_residency_ms'))
                if rc6_paths:
                    cache_file = '/tmp/.intel_gpu_rc6_cache.json'
                    try:
                        cur_rc6 = int(open(rc6_paths[0]).read().strip())
                        now = time.time()
                        cached = None
                        if os.path.exists(cache_file):
                            try:
                                with open(cache_file, 'r') as cf:
                                    cached = json.load(cf)
                            except Exception:
                                pass
                        if cached and 'time' in cached and 'rc6' in cached:
                            dt_ms = (now - cached['time']) * 1000.0
                            dr_ms = cur_rc6 - cached['rc6']
                            if 100.0 <= dt_ms <= 10000.0 and dr_ms >= 0:
                                idle_ratio = min(1.0, max(0.0, dr_ms / dt_ms))
                                gpu_pct = int(round((1.0 - idle_ratio) * 100.0))
                                break
                        if gpu_pct == 0:
                            time.sleep(0.04)
                            t2 = time.time()
                            rc6_2 = int(open(rc6_paths[0]).read().strip())
                            dt_ms = (t2 - now) * 1000.0
                            dr_ms = rc6_2 - cur_rc6
                            idle_ratio = min(1.0, max(0.0, dr_ms / dt_ms)) if dt_ms > 0 else 1.0
                            gpu_pct = int(round((1.0 - idle_ratio) * 100.0))
                            now, cur_rc6 = t2, rc6_2
                            tmp_cache = cache_file + '.tmp'
                            with open(tmp_cache, 'w') as cf:
                                json.dump({'time': now, 'rc6': cur_rc6, 'load': gpu_pct}, cf)
                            os.replace(tmp_cache, cache_file)
                            break
                    except Exception:
                        pass

                act = os.path.join(card, 'gt_act_freq_mhz')
                min_f = os.path.join(card, 'gt_min_freq_mhz')
                max_f = os.path.join(card, 'gt_max_freq_mhz')
                if os.path.exists(act) and os.path.exists(max_f):
                    try:
                        a = float(open(act).read().strip())
                        mx = float(open(max_f).read().strip())
                        mn = float(open(min_f).read().strip()) if os.path.exists(min_f) else 300.0
                        if mx > mn:
                            gpu_pct = int(round(max(0.0, min(100.0, ((a - mn) / (mx - mn)) * 100.0))))
                            break
                    except Exception:
                        pass

    # 6. Battery & Charging Status (High-precision weighted energy/charge calculation for laptops)
    battery_pct = -1
    battery_status = "Unknown"
    e_now_sum = 0.0
    e_full_sum = 0.0
    c_now_sum = 0.0
    c_full_sum = 0.0
    cap_vals = []
    bat_statuses = []
    for bat_dir in sorted(glob.glob("/sys/class/power_supply/*")):
        try:
            with open(os.path.join(bat_dir, "type"), "r") as tf:
                if tf.read().strip().lower() != "battery":
                    continue
        except Exception:
            continue
        scope_path = os.path.join(bat_dir, "scope")
        if os.path.exists(scope_path):
            try:
                if open(scope_path).read().strip().lower() == "device":
                    continue
            except Exception:
                pass
        st_path = os.path.join(bat_dir, "status")
        if os.path.exists(st_path):
            try:
                bat_statuses.append(open(st_path).read().strip())
            except Exception:
                pass
        try:
            en = float(open(os.path.join(bat_dir, "energy_now")).read().strip())
            ef_p = os.path.join(bat_dir, "energy_full")
            if not os.path.exists(ef_p):
                ef_p = os.path.join(bat_dir, "energy_full_design")
            ef = float(open(ef_p).read().strip())
            if ef > 0:
                e_now_sum += max(0.0, en)
                e_full_sum += ef
        except Exception:
            pass
        try:
            cn = float(open(os.path.join(bat_dir, "charge_now")).read().strip())
            cf_p = os.path.join(bat_dir, "charge_full")
            if not os.path.exists(cf_p):
                cf_p = os.path.join(bat_dir, "charge_full_design")
            cf = float(open(cf_p).read().strip())
            if cf > 0:
                c_now_sum += max(0.0, cn)
                c_full_sum += cf
        except Exception:
            pass
        cap_p = os.path.join(bat_dir, "capacity")
        if os.path.exists(cap_p):
            try:
                cap_vals.append(max(0.0, min(100.0, float(open(cap_p).read().strip()))))
            except Exception:
                pass

    if e_full_sum > 0:
        battery_pct = round(max(0.0, min(100.0, (e_now_sum / e_full_sum) * 100.0)), 1)
    elif c_full_sum > 0:
        battery_pct = round(max(0.0, min(100.0, (c_now_sum / c_full_sum) * 100.0)), 1)
    elif cap_vals:
        battery_pct = round(sum(cap_vals) / len(cap_vals), 1)

    if bat_statuses:
        battery_status = next((s for s in bat_statuses if "charging" in s.lower() and "dis" not in s.lower() and "not" not in s.lower()), bat_statuses[0])

    # 7. Network Interface Status (sysfs only, zero subprocesses)
    net_online = False
    net_type = "offline"
    try:
        for iface in sorted(os.listdir("/sys/class/net")):
            if iface == "lo" or iface.startswith(("veth", "docker", "br-", "virbr", "tun", "tap")):
                continue
            op_path = f"/sys/class/net/{iface}/operstate"
            if os.path.exists(op_path):
                with open(op_path, "r") as of:
                    if of.read().strip() == "up":
                        net_online = True
                        if os.path.exists(f"/sys/class/net/{iface}/wireless") or iface.startswith(("wl", "wlan")):
                            net_type = "wifi"
                            break
                        else:
                            net_type = "ethernet"
    except Exception:
        pass

    return {
        "uptime": uptime_str,
        "cpu_pct": cpu_pct,
        "gpu_pct": gpu_pct,
        "ram_used_bytes": ram_used,
        "ram_total_bytes": ram_total,
        "ram_pct": ram_pct,
        "disk_free_bytes": disk_free,
        "disk_total_bytes": disk_total,
        "disk_free_pct": disk_free_pct,
        "battery_pct": battery_pct,
        "battery_status": battery_status,
        "net_online": net_online,
        "net_type": net_type
    }

if __name__ == "__main__":
    stats = get_system_stats()
    print(json.dumps(stats))

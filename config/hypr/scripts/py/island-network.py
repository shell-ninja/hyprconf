#!/usr/bin/env python3
"""
island-network.py — Network, Wi-Fi, and Ethernet state bridge for Quickshell Dynamic Island.
Provides JSON status, available Wi-Fi networks scanning, wired Ethernet telemetry & profile
management (DHCP/Static IPv4, DNS, MTU, Autoconnect), and connection handlers.
"""

import sys
import os
import subprocess
import json
import re
import ipaddress
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
MOCK_FILE = HOME / ".hyprconf" / "hypr" / ".cache" / "mock_wifi.json"


def run_cmd(args, timeout=10):
    try:
        res = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        return res.returncode, res.stdout.strip(), res.stderr.strip()
    except Exception as e:
        return 1, "", str(e)


def read_sys_net(device, prop, default=""):
    try:
        p = Path(f"/sys/class/net/{device}/{prop}")
        if p.exists():
            val = p.read_text(encoding="utf-8").strip()
            return val
    except Exception:
        pass
    return default


def unescape_nmcli(val):
    return val.replace(r"\:", ":").replace(r"\\", "\\")


def parse_nmcli_kv_lines(out):
    """Parse `nmcli -t` key:value lines cleanly."""
    kv = {}
    for line in out.splitlines():
        if ":" not in line:
            continue
        key, _, val = line.partition(":")
        key = key.strip()
        val = unescape_nmcli(val.strip())
        if key:
            kv[key] = val
    return kv


def split_nmcli_fields(line):
    """Split an `nmcli -t` record honoring escaped colons (\\:)."""
    parts = re.split(r"(?<!\\):", line)
    return [unescape_nmcli(p) for p in parts]


def get_status():
    if MOCK_FILE.exists():
        try:
            with open(MOCK_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
                if "status" in data:
                    return data["status"]
        except Exception:
            pass

    _, wifi_out, _ = run_cmd(["nmcli", "-t", "-f", "WIFI", "g"])
    wifi_enabled = wifi_out.lower() == "enabled"

    code, dev_out, _ = run_cmd(["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION,DEVICE", "device"])

    conn_type = "none"
    conn_name = "Disconnected"
    is_connected = False
    signal = 0
    has_ethernet = False
    has_wifi = False

    if code == 0 and dev_out:
        lines = dev_out.splitlines()
        for line in lines:
            parts = split_nmcli_fields(line)
            if len(parts) < 3:
                continue
            dtype = parts[0].lower()
            dstate = parts[1].lower()
            dconn = parts[2]
            if dtype == "ethernet":
                has_ethernet = True
            elif dtype == "wifi":
                has_wifi = True

            if dstate == "connected":
                if dtype == "ethernet":
                    conn_type = "ethernet"
                    conn_name = dconn or "Ethernet"
                    is_connected = True
                    signal = 100
                    break
                elif dtype == "wifi":
                    conn_type = "wifi"
                    conn_name = dconn or "Wi-Fi"
                    is_connected = True

    if not is_connected:
        if has_ethernet and (not has_wifi or not wifi_enabled):
            conn_type = "ethernet"
        elif has_wifi:
            conn_type = "wifi"

    # If connected to Wi-Fi, get accurate active signal and SSID
    if conn_type == "wifi" and is_connected:
        code_act, act_out, _ = run_cmd(["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SSID", "device", "wifi"])
        if code_act == 0 and act_out:
            for aline in act_out.splitlines():
                if aline.startswith("yes:"):
                    aparts = split_nmcli_fields(aline)
                    if len(aparts) >= 2 and aparts[1].isdigit():
                        signal = int(aparts[1])
                    if len(aparts) >= 3:
                        assid = aparts[2].strip()
                        if assid and assid != "--":
                            conn_name = assid
                    break

        if signal == 0 or conn_name == "Wi-Fi":
            _, wlist_out, _ = run_cmd(["nmcli", "-t", "-f", "IN-USE,SIGNAL,SSID", "device", "wifi", "list"])
            if wlist_out:
                for wline in wlist_out.splitlines():
                    if wline.startswith("*:"):
                        wparts = split_nmcli_fields(wline)
                        if len(wparts) >= 2 and wparts[1].isdigit():
                            signal = int(wparts[1])
                        if len(wparts) >= 3:
                            found_ssid = wparts[2].strip()
                            if found_ssid and found_ssid != "--":
                                conn_name = found_ssid
                        break

    return {
        "connected": is_connected,
        "type": conn_type,
        "name": conn_name,
        "signal": signal,
        "wifi_enabled": wifi_enabled,
        "has_ethernet": has_ethernet,
        "has_wifi": has_wifi,
    }


def get_saved_connections():
    code, out, _ = run_cmd(["nmcli", "-t", "-f", "NAME,TYPE", "connection", "show"])
    saved = set()
    if code == 0 and out:
        for line in out.splitlines():
            parts = split_nmcli_fields(line)
            if len(parts) >= 2 and ("wireless" in parts[1] or "wifi" in parts[1]):
                saved.add(parts[0])
    return saved


def get_wifi_list():
    if MOCK_FILE.exists():
        try:
            with open(MOCK_FILE, "r", encoding="utf-8") as f:
                data = json.load(f)
                if "networks" in data:
                    return {
                        "wifi_enabled": data.get("wifi_enabled", True),
                        "networks": data["networks"]
                    }
        except Exception:
            pass

    _, wifi_out, _ = run_cmd(["nmcli", "-t", "-f", "WIFI", "g"])
    wifi_enabled = wifi_out.lower() == "enabled"

    if not wifi_enabled:
        return {
            "wifi_enabled": False,
            "networks": []
        }

    saved_conns = get_saved_connections()

    # Query Wi-Fi list (auto rescan)
    code, out, err = run_cmd(["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY,BARS", "device", "wifi", "list"])

    networks_map = {}
    if code == 0 and out:
        for line in out.splitlines():
            parts = split_nmcli_fields(line)
            if len(parts) < 4:
                continue

            in_use = (parts[0] == "*")
            ssid = parts[1]
            if not ssid or ssid == "--":
                continue

            signal_str = parts[2]
            try:
                signal = int(signal_str)
            except ValueError:
                signal = 0

            security = parts[3] if len(parts) > 3 else ""
            is_secured = bool(security and security != "--" and security.lower() != "none")
            is_saved = ssid in saved_conns

            if ssid not in networks_map or signal > networks_map[ssid]["signal"] or in_use:
                networks_map[ssid] = {
                    "ssid": ssid,
                    "signal": signal,
                    "security": security if is_secured else "Open",
                    "is_secured": is_secured,
                    "is_connected": in_use,
                    "is_saved": is_saved
                }

    networks = list(networks_map.values())
    networks.sort(key=lambda n: (
        not n["is_connected"],
        not n["is_saved"],
        -n["signal"]
    ))

    return {
        "wifi_enabled": True,
        "networks": networks
    }


def connect_wifi(ssid, password=""):
    if not ssid:
        return {"success": False, "message": "SSID cannot be empty"}

    saved_conns = get_saved_connections()

    if ssid in saved_conns and not password:
        code, out, err = run_cmd(["nmcli", "connection", "up", "id", ssid], timeout=25)
        if code == 0:
            return {"success": True, "message": f"Connected to {ssid}"}

    cmd = ["nmcli", "device", "wifi", "connect", ssid]
    if password:
        cmd.extend(["password", password])

    code, out, err = run_cmd(cmd, timeout=30)
    if code == 0:
        return {"success": True, "message": f"Successfully connected to {ssid}"}
    else:
        err_msg = err or out or "Connection failed"
        err_msg = re.sub(r"^Error:\s*", "", err_msg)
        return {"success": False, "message": err_msg}


def disconnect_wifi(ssid=""):
    if ssid:
        code, out, err = run_cmd(["nmcli", "connection", "down", "id", ssid])
        return {"success": code == 0, "message": out or err}
    else:
        code, out, err = run_cmd(["bash", "-c", "nmcli -t -f DEVICE,TYPE dev | awk -F: '$2==\"wifi\" {print $1}' | xargs -r -n1 nmcli dev disconnect"])
        return {"success": code == 0, "message": out or err}


def toggle_wifi():
    _, wifi_out, _ = run_cmd(["nmcli", "-t", "-f", "WIFI", "g"])
    is_on = wifi_out.lower() == "enabled"
    new_state = "off" if is_on else "on"
    run_cmd(["nmcli", "radio", "wifi", new_state])
    return {"wifi_enabled": not is_on}


# ── ETHERNET HARDWARE & PROFILE MANAGEMENT ───────────────────────────────────

def get_ethernet_info():
    devices = []
    code, dev_out, _ = run_cmd(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"])

    active_device = ""
    active_conn_name = ""

    if code == 0 and dev_out:
        for line in dev_out.splitlines():
            parts = split_nmcli_fields(line)
            if len(parts) < 4:
                continue
            dev_name, dev_type, dev_state, dev_conn = parts[0], parts[1].lower(), parts[2].lower(), parts[3]
            if dev_type != "ethernet":
                continue

            _, show_out, _ = run_cmd(["nmcli", "-t", "device", "show", dev_name])
            kv = parse_nmcli_kv_lines(show_out)

            carrier_raw = kv.get("WIRED-PROPERTIES.CARRIER", "") or read_sys_net(dev_name, "carrier", "0")
            carrier = carrier_raw.lower() in ("on", "1", "true", "yes")

            speed_raw = read_sys_net(dev_name, "speed", "")
            speed_mbps = int(speed_raw) if speed_raw.lstrip("-").isdigit() else 0
            if speed_mbps <= 0:
                speed_mbps = 0
            duplex = read_sys_net(dev_name, "duplex", "")

            dns_list = []
            for k, v in kv.items():
                if k.startswith("IP4.DNS[") and v:
                    dns_list.append(v)

            is_conn = dev_state.startswith("connected")
            if is_conn and not active_device:
                active_device = dev_name
                active_conn_name = dev_conn or kv.get("GENERAL.CONNECTION", "")

            devices.append({
                "device": dev_name,
                "state": dev_state,
                "connected": is_conn,
                "carrier": carrier,
                "connection": "" if dev_conn == "--" else (dev_conn or kv.get("GENERAL.CONNECTION", "")),
                "mac": kv.get("GENERAL.HWADDR", ""),
                "mtu": kv.get("GENERAL.MTU", "1500"),
                "speed_mbps": speed_mbps,
                "speed_label": f"{speed_mbps} Mb/s" if speed_mbps > 0 else ("Unplugged" if not carrier else "Auto"),
                "duplex": duplex,
                "ip4_address": kv.get("IP4.ADDRESS[1]", ""),
                "ip4_gateway": kv.get("IP4.GATEWAY", ""),
                "ip4_dns": dns_list,
                "ip6_address": kv.get("IP6.ADDRESS[1]", ""),
            })

    if not active_device and devices:
        active_device = devices[0]["device"]

    # Query saved 802-3-ethernet connection profiles
    profiles = []
    active_profile_uuid = ""
    c_code, c_out, _ = run_cmd(["nmcli", "-t", "-f", "UUID,NAME,TYPE,DEVICE,ACTIVE", "connection", "show"])
    if c_code == 0 and c_out:
        for line in c_out.splitlines():
            parts = split_nmcli_fields(line)
            if len(parts) < 5:
                continue
            uuid, name, ctype, cdev, cact = parts[0], parts[1], parts[2].lower(), parts[3], parts[4].lower()
            if "ethernet" not in ctype:
                continue

            is_active = cact == "yes"
            if is_active and not active_profile_uuid:
                active_profile_uuid = uuid

            fields = ",".join([
                "connection.id",
                "connection.interface-name",
                "connection.autoconnect",
                "ipv4.method",
                "ipv4.addresses",
                "ipv4.gateway",
                "ipv4.dns",
                "ipv4.ignore-auto-dns",
                "802-3-ethernet.mtu",
            ])
            _, p_out, _ = run_cmd(["nmcli", "-t", "-f", fields, "connection", "show", "uuid", uuid])
            pkv = parse_nmcli_kv_lines(p_out)

            if is_active and not active_conn_name:
                active_conn_name = name

            profiles.append({
                "uuid": uuid,
                "name": pkv.get("connection.id", name),
                "interface_name": pkv.get("connection.interface-name", ""),
                "device": "" if cdev == "--" else cdev,
                "active": is_active,
                "autoconnect": pkv.get("connection.autoconnect", "yes").lower() == "yes",
                "ip4_method": pkv.get("ipv4.method", "auto"),
                "ip4_addresses": pkv.get("ipv4.addresses", ""),
                "ip4_gateway": pkv.get("ipv4.gateway", ""),
                "ip4_dns": pkv.get("ipv4.dns", ""),
                "ignore_auto_dns": pkv.get("ipv4.ignore-auto-dns", "no").lower() == "yes",
                "mtu": pkv.get("802-3-ethernet.mtu", "auto") or "auto",
            })

    profiles.sort(key=lambda p: (not p["active"], p["name"].lower()))

    return {
        "devices": devices,
        "profiles": profiles,
        "active_device": active_device,
        "active_profile_uuid": active_profile_uuid,
        "active_connection": active_conn_name,
    }


def eth_connect(uuid="", device=""):
    if uuid:
        cmd = ["nmcli", "connection", "up", "uuid", uuid]
        if device:
            cmd.extend(["ifname", device])
        code, out, err = run_cmd(cmd, timeout=20)
    elif device:
        code, out, err = run_cmd(["nmcli", "device", "connect", device], timeout=20)
    else:
        info = get_ethernet_info()
        if info["profiles"]:
            code, out, err = run_cmd(["nmcli", "connection", "up", "uuid", info["profiles"][0]["uuid"]], timeout=20)
        elif info["active_device"]:
            code, out, err = run_cmd(["nmcli", "device", "connect", info["active_device"]], timeout=20)
        else:
            return {"success": False, "message": "No Ethernet device or profile found"}

    msg = re.sub(r"^Error:\s*", "", err or out or ("Connected" if code == 0 else "Failed to connect"))
    return {"success": code == 0, "message": msg}


def eth_disconnect(device="", uuid=""):
    if uuid:
        code, out, err = run_cmd(["nmcli", "connection", "down", "uuid", uuid], timeout=15)
    elif device:
        code, out, err = run_cmd(["nmcli", "device", "disconnect", device], timeout=15)
    else:
        code, out, err = run_cmd([
            "bash", "-c",
            "nmcli -t -f DEVICE,TYPE,STATE dev | awk -F: '$2==\"ethernet\" && $3==\"connected\" {print $1}' | xargs -r -n1 nmcli dev disconnect"
        ], timeout=15)

    msg = re.sub(r"^Error:\s*", "", err or out or ("Disconnected" if code == 0 else "Failed to disconnect"))
    return {"success": code == 0, "message": msg}


def eth_renew(uuid="", device=""):
    if not uuid:
        info = get_ethernet_info()
        uuid = info.get("active_profile_uuid", "")
        if not uuid and info["profiles"]:
            uuid = info["profiles"][0]["uuid"]
    if uuid:
        code, out, err = run_cmd(["nmcli", "connection", "up", "uuid", uuid], timeout=20)
        msg = re.sub(r"^Error:\s*", "", err or out or ("Lease renewed" if code == 0 else "Failed to renew"))
        return {"success": code == 0, "message": msg}
    return eth_connect(device=device)


def eth_create(name, device=""):
    name = (name or "").strip()
    if not name:
        return {"success": False, "message": "Profile name cannot be empty"}

    if not device:
        info = get_ethernet_info()
        device = info.get("active_device", "")

    cmd = ["nmcli", "connection", "add", "type", "ethernet", "con-name", name]
    if device:
        cmd.extend(["ifname", device])
    else:
        cmd.extend(["ifname", "*"])

    code, out, err = run_cmd(cmd, timeout=15)
    msg = re.sub(r"^Error:\s*", "", err or out or ("Profile created" if code == 0 else "Failed to create profile"))
    return {"success": code == 0, "message": msg}


def eth_delete(uuid):
    if not uuid:
        return {"success": False, "message": "Profile UUID required"}
    code, out, err = run_cmd(["nmcli", "connection", "delete", "uuid", uuid], timeout=15)
    msg = re.sub(r"^Error:\s*", "", err or out or ("Profile deleted" if code == 0 else "Failed to delete profile"))
    return {"success": code == 0, "message": msg}


def eth_config(payload_str):
    try:
        cfg = json.loads(payload_str)
    except Exception as e:
        return {"success": False, "message": f"Invalid config payload: {e}"}

    uuid = (cfg.get("uuid") or "").strip()
    if not uuid:
        return {"success": False, "message": "Connection UUID is required"}

    name = (cfg.get("name") or "").strip()
    method = (cfg.get("method") or "auto").strip().lower()
    if method not in ("auto", "manual"):
        return {"success": False, "message": "Method must be 'auto' (DHCP) or 'manual' (Static)"}

    addresses = (cfg.get("addresses") or "").strip()
    gateway = (cfg.get("gateway") or "").strip()
    dns_raw = (cfg.get("dns") or "").strip()
    ignore_auto_dns = bool(cfg.get("ignore_auto_dns", False))
    autoconnect = bool(cfg.get("autoconnect", True))
    mtu_raw = str(cfg.get("mtu") or "auto").strip().lower()
    apply_now = bool(cfg.get("apply", True))

    # Validate IPv4 addresses / gateway when manual
    if method == "manual":
        if not addresses:
            return {"success": False, "message": "Static IPv4 address is required (e.g. 192.168.10.50/24)"}
        norm_addrs = []
        for token in re.split(r"[\s,;]+", addresses):
            if not token:
                continue
            if "/" not in token:
                token = f"{token}/24"
            try:
                iface = ipaddress.IPv4Interface(token)
                norm_addrs.append(str(iface))
            except Exception:
                return {"success": False, "message": f"Invalid IPv4 CIDR: {token}"}
        addresses = ",".join(norm_addrs)

        if gateway:
            try:
                ipaddress.IPv4Address(gateway)
            except Exception:
                return {"success": False, "message": f"Invalid gateway IPv4 address: {gateway}"}
    else:
        addresses = ""
        gateway = ""

    # Validate DNS entries if provided
    dns_list = []
    if dns_raw:
        for token in re.split(r"[\s,;]+", dns_raw):
            if not token:
                continue
            try:
                ipaddress.IPv4Address(token)
                dns_list.append(token)
            except Exception:
                return {"success": False, "message": f"Invalid DNS IPv4 address: {token}"}
    dns_str = " ".join(dns_list)

    # Validate MTU
    if mtu_raw in ("", "auto", "0"):
        mtu_val = "auto"
    else:
        if not mtu_raw.isdigit() or not (576 <= int(mtu_raw) <= 9000):
            return {"success": False, "message": "MTU must be 'auto' or between 576 and 9000"}
        mtu_val = mtu_raw

    cmd = ["nmcli", "connection", "modify", "uuid", uuid]
    if name:
        cmd.extend(["connection.id", name])
    cmd.extend([
        "connection.autoconnect", "yes" if autoconnect else "no",
        "ipv4.method", method,
        "ipv4.addresses", addresses,
        "ipv4.gateway", gateway,
        "ipv4.dns", dns_str,
        "ipv4.ignore-auto-dns", "yes" if (ignore_auto_dns and bool(dns_str)) else "no",
        "802-3-ethernet.mtu", mtu_val,
    ])

    code, out, err = run_cmd(cmd, timeout=15)
    if code != 0:
        msg = re.sub(r"^Error:\s*", "", err or out or "Failed to update connection settings")
        return {"success": False, "message": msg}

    if apply_now:
        up_code, up_out, up_err = run_cmd(["nmcli", "connection", "up", "uuid", uuid], timeout=20)
        if up_code != 0:
            msg = re.sub(r"^Error:\s*", "", up_err or up_out or "Saved settings, but activation failed")
            return {"success": False, "message": msg}

    return {"success": True, "message": "Ethernet settings saved and applied" if apply_now else "Ethernet settings saved"}


def open_nmtui():
    try:
        subprocess.Popen(["kitty", "--title", "floating", "-e", "nmtui"])
        return {"success": True, "message": "nmtui launched"}
    except Exception as e:
        return {"success": False, "message": str(e)}


def main():
    if len(sys.argv) < 2:
        print(json.dumps(get_status()))
        return

    action = sys.argv[1].lower()

    if action in ("status", "get"):
        print(json.dumps(get_status()))
    elif action in ("list", "wifi-list", "scan"):
        print(json.dumps(get_wifi_list()))
    elif action == "connect":
        ssid = sys.argv[2] if len(sys.argv) > 2 else ""
        password = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(connect_wifi(ssid, password)))
    elif action == "disconnect":
        ssid = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(disconnect_wifi(ssid)))
    elif action in ("toggle", "toggle-wifi"):
        print(json.dumps(toggle_wifi()))
    elif action in ("eth-info", "ethernet-info", "eth-status", "ethernet-status"):
        print(json.dumps(get_ethernet_info()))
    elif action in ("eth-connect", "ethernet-connect"):
        uuid = sys.argv[2] if len(sys.argv) > 2 else ""
        device = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(eth_connect(uuid, device)))
    elif action in ("eth-disconnect", "ethernet-disconnect"):
        device = sys.argv[2] if len(sys.argv) > 2 else ""
        uuid = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(eth_disconnect(device, uuid)))
    elif action in ("eth-renew", "ethernet-renew"):
        uuid = sys.argv[2] if len(sys.argv) > 2 else ""
        device = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(eth_renew(uuid, device)))
    elif action in ("eth-create", "ethernet-create"):
        name = sys.argv[2] if len(sys.argv) > 2 else ""
        device = sys.argv[3] if len(sys.argv) > 3 else ""
        print(json.dumps(eth_create(name, device)))
    elif action in ("eth-delete", "ethernet-delete"):
        uuid = sys.argv[2] if len(sys.argv) > 2 else ""
        print(json.dumps(eth_delete(uuid)))
    elif action in ("eth-config", "ethernet-config"):
        payload = sys.argv[2] if len(sys.argv) > 2 else "{}"
        print(json.dumps(eth_config(payload)))
    elif action in ("nmtui", "open-nmtui"):
        print(json.dumps(open_nmtui()))
    else:
        print(json.dumps({"error": f"Unknown action: {action}"}))


if __name__ == "__main__":
    main()

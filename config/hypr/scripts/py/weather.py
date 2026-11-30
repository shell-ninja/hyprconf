#!/usr/bin/env python3
"""
Dynamic Weather Fetcher & Cache Manager for Hyprland / Quickshell
Fetches live weather and astronomy data from Open-Meteo (with wttr.in fallback)
using configured City and Country. Generates current conditions and 7-day forecast.
"""
import json
import os
import sys
import tempfile
import time
import urllib.parse
import urllib.request
from datetime import datetime
from pathlib import Path

HOME = Path(os.environ.get("HOME", str(Path.home())))
USER_LOCKSCREEN = HOME / ".local/share/hyprconf/lockscreen.json"
LEGACY_LOCKSCREEN = HOME / ".hyprconf/quickshell/lockscreen.json"
CONFIG_FILE = USER_LOCKSCREEN if USER_LOCKSCREEN.exists() else LEGACY_LOCKSCREEN
WEATHER_LOC_FILE = HOME / ".local/share/hyprconf/weather_location.json"
LOCAL_CACHE_FILE = HOME / ".local/share/hyprconf/.cache/weather.json"
CACHE_FILE = HOME / ".hyprconf/hypr/.cache/weather_cache.json"
CACHE_TTL = 900  # 15 minutes

WMO_MAP = {
    0: ("Clear sky", "sunny"),
    1: ("Mainly clear", "sunny"),
    2: ("Partly cloudy", "cloudy"),
    3: ("Overcast", "cloudy"),
    45: ("Foggy", "fog"),
    48: ("Depositing rime fog", "fog"),
    51: ("Light drizzle", "rain"),
    53: ("Moderate drizzle", "rain"),
    55: ("Dense drizzle", "rain"),
    56: ("Light freezing drizzle", "snow"),
    57: ("Dense freezing drizzle", "snow"),
    61: ("Slight rain", "rain"),
    63: ("Moderate rain", "rain"),
    65: ("Heavy rain", "rain"),
    66: ("Light freezing rain", "snow"),
    67: ("Heavy freezing rain", "snow"),
    71: ("Slight snow fall", "snow"),
    73: ("Moderate snow fall", "snow"),
    75: ("Heavy snow fall", "snow"),
    77: ("Snow grains", "snow"),
    80: ("Slight rain showers", "rain"),
    81: ("Moderate rain showers", "rain"),
    82: ("Violent rain showers", "rain"),
    85: ("Slight snow showers", "snow"),
    86: ("Heavy snow showers", "snow"),
    95: ("Thunderstorm", "thunder"),
    96: ("Thunderstorm with slight hail", "thunder"),
    99: ("Thunderstorm with heavy hail", "thunder"),
}


def deg_to_compass(deg: float) -> str:
    """Convert degree heading (0-360) to 16-point compass string."""
    try:
        val = int((float(deg) / 22.5) + 0.5)
        points = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
        return points[(val % 16)]
    except Exception:
        return "N"


_INVALID_LOC_TOKENS = {"", "offline", "local", "loading...", "unknown", "location not configured", "location not set"}


def _is_valid_loc_token(val: str) -> bool:
    return bool(val and val.strip().lower() not in _INVALID_LOC_TOKENS)


def _split_city_country(city: str, country: str):
    c = (city or "").strip()
    co = (country or "").strip()
    if "," in c and not co:
        parts = [p.strip() for p in c.split(",", 1)]
        c, co = parts[0], parts[1]
    if not _is_valid_loc_token(c):
        c = ""
    if not _is_valid_loc_token(co):
        co = ""
    return c, co


def _atomic_write_json(path: Path, payload: dict) -> bool:
    try:
        target = Path(os.path.realpath(path))
        target.parent.mkdir(parents=True, exist_ok=True)
        fd, tmp = tempfile.mkstemp(dir=target.parent, prefix=f".{target.stem}_", suffix=".tmp")
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=4)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, target)
        return True
    except Exception:
        return False


def _is_offline_payload(data: dict) -> bool:
    if not isinstance(data, dict) or not data:
        return True
    if data.get("offline") is True:
        return True
    cond = str(data.get("condition", "")).strip().lower()
    loc = str(data.get("location", "")).strip().lower()
    return cond.startswith("offline") or loc == "offline"


def _read_lockscreen_location(path: Path):
    try:
        if path.exists():
            with open(path, "r", encoding="utf-8") as f:
                data = json.load(f)
                modules = data.get("modules", {})
                return _split_city_country(modules.get("weather_city", ""), modules.get("weather_country", ""))
    except Exception:
        pass
    return "", ""


def load_location_config():
    """Load saved weather city and country from dedicated store, lockscreen.json, or cache."""
    # 1. Dedicated durable user location file (immune to lockscreen resets/presets)
    try:
        if WEATHER_LOC_FILE.exists():
            with open(WEATHER_LOC_FILE, "r", encoding="utf-8") as f:
                loc_data = json.load(f)
                c, co = _split_city_country(loc_data.get("city", ""), loc_data.get("country", ""))
                if c or co:
                    # Keep lockscreen.json in sync if it was wiped/empty
                    ls_c, ls_co = _read_lockscreen_location(USER_LOCKSCREEN)
                    if not ls_c and not ls_co:
                        save_location_config(c, co)
                    return c, co
    except Exception:
        pass

    # 2. User / legacy lockscreen.json
    for cfg_path in (USER_LOCKSCREEN, LEGACY_LOCKSCREEN):
        c, co = _read_lockscreen_location(cfg_path)
        if c or co:
            _atomic_write_json(WEATHER_LOC_FILE, {"city": c, "country": co})
            return c, co

    # 3. Auto-recover from non-offline weather cache if lockscreen.json was reset
    for cache_path in (LOCAL_CACHE_FILE, CACHE_FILE):
        try:
            if cache_path.exists():
                with open(cache_path, "r", encoding="utf-8") as f:
                    cdata = json.load(f)
                    if cdata.get("configured", True) is False:
                        continue
                    c, co = _split_city_country(cdata.get("city", ""), cdata.get("country", ""))
                    if c or co:
                        save_location_config(c, co)
                        return c, co
        except Exception:
            pass

    return "", ""


def save_location_config(city: str, country: str):
    """Save weather_city and weather_country atomically to durable config and lockscreen.json."""
    c, co = _split_city_country(city, country)
    if not c and not co:
        return False

    ok_loc = _atomic_write_json(WEATHER_LOC_FILE, {"city": c, "country": co})
    ok_ls = False
    try:
        target = Path(os.path.realpath(USER_LOCKSCREEN if USER_LOCKSCREEN.parent.exists() else CONFIG_FILE))
        target.parent.mkdir(parents=True, exist_ok=True)
        data = {}
        if target.exists():
            with open(target, "r", encoding="utf-8") as f:
                data = json.load(f)
        if "modules" not in data or not isinstance(data["modules"], dict):
            data["modules"] = {}
        data["modules"]["weather_city"] = c
        data["modules"]["weather_country"] = co
        ok_ls = _atomic_write_json(target, data)
    except Exception as e:
        print(f"Error saving location config: {e}", file=sys.stderr)
    return ok_loc or ok_ls


def _location_matches(cached: dict, city: str, country: str) -> bool:
    if not cached:
        return False
    tc, tco = _split_city_country(city, country)
    cc, cco = _split_city_country(cached.get("city", ""), cached.get("country", ""))
    if not tc and not tco:
        return False
    if tc and cc.lower() != tc.lower():
        return False
    if tco and cco and cco.lower() != tco.lower():
        return False
    return True


def get_cached_weather(max_age=CACHE_TTL, city: str = "", country: str = "", allow_offline: bool = False):
    """Return cached weather data if still valid and matching location."""
    for path in (CACHE_FILE, LOCAL_CACHE_FILE):
        try:
            if not path.exists():
                continue
            with open(path, "r", encoding="utf-8") as f:
                data = json.load(f)
            if not allow_offline and _is_offline_payload(data):
                continue
            if max_age is not None:
                age = time.time() - data.get("timestamp", 0)
                if age >= max_age:
                    continue
            if (city or country) and not _location_matches(data, city, country):
                continue
            return data
        except Exception:
            pass
    return None


def save_weather_cache(data, overwrite_with_offline: bool = False):
    """Save weather data atomically to both cache locations."""
    if _is_offline_payload(data) and not overwrite_with_offline:
        existing = get_cached_weather(max_age=None, allow_offline=False)
        if existing:
            return
    _atomic_write_json(CACHE_FILE, data)
    _atomic_write_json(LOCAL_CACHE_FILE, data)


def classify_condition(desc: str, code: str = "") -> str:
    """Classify weather condition description into animation archetype."""
    d = desc.lower()
    if any(k in d for k in ["thunder", "storm", "lightning"]):
        return "thunder"
    if any(k in d for k in ["snow", "blizzard", "sleet", "ice", "frost", "freez"]):
        return "snow"
    if any(k in d for k in ["rain", "drizzle", "shower"]):
        return "rain"
    if any(k in d for k in ["fog", "mist", "haze", "smoke", "dust", "sand"]):
        return "fog"
    if any(k in d for k in ["overcast", "cloud", "gloomy"]):
        return "cloudy"
    if any(k in d for k in ["sun", "clear"]):
        return "sunny"
    return "clear"


def parse_time_12h(time_str: str) -> float:
    """Convert '06:15 AM' to minutes from midnight (0.0 to 1440.0)."""
    try:
        t = datetime.strptime(time_str.strip(), "%I:%M %p")
        return float(t.hour * 60 + t.minute)
    except Exception:
        return 360.0  # default 6:00 AM


def calculate_day_progress(sunrise_str: str, sunset_str: str) -> float:
    """Calculate progress (0.0 to 1.0) along the daylight arc."""
    try:
        now = datetime.now()
        cur_min = float(now.hour * 60 + now.minute)
        sr_min = parse_time_12h(sunrise_str)
        ss_min = parse_time_12h(sunset_str)
        if ss_min <= sr_min:
            ss_min += 720.0
        if cur_min < sr_min:
            return 0.0
        if cur_min > ss_min:
            return 1.0
        return max(0.0, min(1.0, (cur_min - sr_min) / (ss_min - sr_min)))
    except Exception:
        return 0.5


def _normalize_country(value: str) -> str:
    """Normalize common country names and ISO abbreviations for matching."""
    v = (value or "").strip().lower()
    aliases = {
        "us": "united states",
        "usa": "united states",
        "u.s.": "united states",
        "u.s.a.": "united states",
        "uk": "united kingdom",
        "u.k.": "united kingdom",
        "gb": "united kingdom",
        "great britain": "united kingdom",
        "uae": "united arab emirates",
        "bd": "bangladesh",
    }
    return aliases.get(v, v)


def _match_geo_result(results, country: str):
    """Select the geocoding result matching country (or country_code) when provided."""
    if not results:
        return None
    if not country:
        return results[0]

    target = _normalize_country(country)
    for item in results:
        item_country = _normalize_country(item.get("country", ""))
        item_code = (item.get("country_code", "") or "").strip().lower()
        if item_country == target or item_code == target or target in item_country or item_country in target:
            return item
    return None


def fetch_open_meteo(city: str, country: str):
    """Fetch structured live weather + 7-day forecast from Open-Meteo."""
    city = (city or "").strip()
    country = (country or "").strip()
    query = f"{city}, {country}" if (city and country) else (city or country)

    results = None
    loc = None
    if city:
        geo_url = f"https://geocoding-api.open-meteo.com/v1/search?name={urllib.parse.quote(city)}&count=10"
        req_geo = urllib.request.Request(geo_url, headers={"User-Agent": "Hyprland-Quickshell/1.0"})
        with urllib.request.urlopen(req_geo, timeout=3.5) as resp:
            results = json.loads(resp.read().decode("utf-8")).get("results")
        loc = _match_geo_result(results, country)

    if not loc and query:
        geo_url = f"https://geocoding-api.open-meteo.com/v1/search?name={urllib.parse.quote(query)}&count=5"
        req_geo = urllib.request.Request(geo_url, headers={"User-Agent": "Hyprland-Quickshell/1.0"})
        with urllib.request.urlopen(req_geo, timeout=3.5) as resp:
            q_results = json.loads(resp.read().decode("utf-8")).get("results")
        loc = _match_geo_result(q_results, country) or (q_results[0] if q_results else None)

    if not loc and results:
        loc = results[0]

    if not loc:
        raise ValueError(f"Location '{query}' could not be resolved.")

    lat = loc["latitude"]
    lon = loc["longitude"]
    res_city = loc.get("name", city)
    res_country = loc.get("country", country)

    fc_url = (
        f"https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}"
        f"&current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m,wind_direction_10m,surface_pressure"
        f"&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=24"
        f"&daily=weather_code,temperature_2m_max,temperature_2m_min,apparent_temperature_max,apparent_temperature_min,sunrise,sunset,uv_index_max,precipitation_probability_max,precipitation_sum"
        f"&timezone=auto"
    )
    req_fc = urllib.request.Request(fc_url, headers={"User-Agent": "Hyprland-Quickshell/1.0"})

    with urllib.request.urlopen(req_fc, timeout=4.0) as resp:
        fc = json.loads(resp.read().decode("utf-8"))

    cur = fc.get("current", {})
    hourly = fc.get("hourly", {})
    daily = fc.get("daily", {})

    temp_c_val = cur.get("temperature_2m", 20.0)
    feels_c_val = cur.get("apparent_temperature", temp_c_val)
    temp_c = str(round(temp_c_val))
    temp_f = str(round(temp_c_val * 9 / 5 + 32))
    feels_c = str(round(feels_c_val))
    feels_f = str(round(feels_c_val * 9 / 5 + 32))

    wmo_code = cur.get("weather_code", 0)
    desc, cat = WMO_MAP.get(wmo_code, ("Clear sky", "sunny"))
    is_day = bool(cur.get("is_day", 1))

    humidity = str(round(cur.get("relative_humidity_2m", 50)))
    wind_kph = str(round(cur.get("wind_speed_10m", 10)))
    wind_deg = cur.get("wind_direction_10m", 0)
    wind_dir = deg_to_compass(wind_deg)
    pressure = str(round(cur.get("surface_pressure", 1013)))

    # Parse daily 7-day forecast
    forecast_list = []
    time_arr = daily.get("time", [])
    max_t_arr = daily.get("temperature_2m_max", [])
    min_t_arr = daily.get("temperature_2m_min", [])
    code_arr = daily.get("weather_code", [])
    pop_arr = daily.get("precipitation_probability_max", [])
    uv_arr = daily.get("uv_index_max", [])
    sunrise_arr = daily.get("sunrise", [])
    sunset_arr = daily.get("sunset", [])

    sunrise_str = "06:00 AM"
    sunset_str = "06:00 PM"
    uv_index = "3"

    for i in range(len(time_arr)):
        date_str = time_arr[i]
        try:
            dt = datetime.strptime(date_str, "%Y-%m-%d")
            day_name = "Today" if i == 0 else ("Tomorrow" if i == 1 else dt.strftime("%a"))
            day_full = dt.strftime("%A")
            display_date = dt.strftime("%b %d")
        except Exception:
            day_name = f"Day {i+1}"
            day_full = day_name
            display_date = date_str

        code = code_arr[i] if i < len(code_arr) else 0
        d_desc, d_cat = WMO_MAP.get(code, ("Clear", "sunny"))
        t_max_c = round(max_t_arr[i]) if i < len(max_t_arr) else 20
        t_min_c = round(min_t_arr[i]) if i < len(min_t_arr) else 10
        t_max_f = round(t_max_c * 9 / 5 + 32)
        t_min_f = round(t_min_c * 9 / 5 + 32)
        pop = round(pop_arr[i]) if (i < len(pop_arr) and pop_arr[i] is not None) else 0
        uv = round(uv_arr[i]) if (i < len(uv_arr) and uv_arr[i] is not None) else 3

        if i == 0:
            uv_index = str(uv)
            if i < len(sunrise_arr) and sunrise_arr[i]:
                try:
                    sunrise_str = datetime.fromisoformat(sunrise_arr[i]).strftime("%I:%M %p")
                except Exception:
                    pass
            if i < len(sunset_arr) and sunset_arr[i]:
                try:
                    sunset_str = datetime.fromisoformat(sunset_arr[i]).strftime("%I:%M %p")
                except Exception:
                    pass

        forecast_list.append({
            "date": date_str,
            "display_date": display_date,
            "day": day_name,
            "day_full": day_full,
            "temp_max_C": str(t_max_c),
            "temp_min_C": str(t_min_c),
            "temp_max_F": str(t_max_f),
            "temp_min_F": str(t_min_f),
            "condition": d_desc,
            "weather_category": d_cat,
            "weather_code": str(code),
            "pop": int(pop),
            "uv": int(uv),
        })

    day_progress = calculate_day_progress(sunrise_str, sunset_str)
    location_display = f"{res_city}, {res_country}" if (res_city and res_country) else (res_city or query)
    summary_text = f"{temp_c}°C • {desc}"

    # Parse 8 evenly spaced 3-hour outlook points across next 24h
    hourly_list = []
    h_time_arr = hourly.get("time", [])
    h_temp_arr = hourly.get("temperature_2m", [])
    h_code_arr = hourly.get("weather_code", [])
    h_pop_arr = hourly.get("precipitation_probability", [])
    h_day_arr = hourly.get("is_day", [])
    for idx in range(0, min(24, len(h_time_arr)), 3):
        t_raw = h_time_arr[idx]
        if idx == 0:
            label = "Now"
        else:
            try:
                dt_h = datetime.fromisoformat(t_raw)
                label = dt_h.strftime("%I %p").lstrip("0")
            except Exception:
                label = t_raw[-5:]
        h_tc = round(h_temp_arr[idx]) if idx < len(h_temp_arr) and h_temp_arr[idx] is not None else round(temp_c_val)
        h_tf = round(h_tc * 9 / 5 + 32)
        h_wcode = h_code_arr[idx] if idx < len(h_code_arr) and h_code_arr[idx] is not None else wmo_code
        h_desc, h_cat = WMO_MAP.get(h_wcode, (desc, cat))
        h_pop = round(h_pop_arr[idx]) if idx < len(h_pop_arr) and h_pop_arr[idx] is not None else 0
        h_is_day = bool(h_day_arr[idx]) if idx < len(h_day_arr) else is_day
        hourly_list.append({
            "label": label,
            "temp_C": int(h_tc),
            "temp_F": int(h_tf),
            "condition": h_desc,
            "weather_category": h_cat,
            "weather_code": str(h_wcode),
            "pop": int(h_pop),
            "is_day": h_is_day,
        })

    return {
        "configured": True,
        "city": res_city,
        "country": res_country,
        "location": location_display,
        "text": summary_text,
        "temp_C": temp_c,
        "temp_F": temp_f,
        "feels_like_C": feels_c,
        "feels_like_F": feels_f,
        "condition": desc,
        "weather_category": cat,
        "weather_code": str(wmo_code),
        "humidity": humidity,
        "wind_speed": wind_kph,
        "wind_dir": wind_dir,
        "pressure": pressure,
        "visibility": "10",
        "uv_index": uv_index,
        "sunrise": sunrise_str,
        "sunset": sunset_str,
        "moon_phase": "Waxing Gibbous",
        "day_progress": day_progress,
        "is_day": is_day,
        "forecast_7days": forecast_list,
        "hourly": hourly_list,
        "timestamp": time.time()
    }


def fetch_wttr(city: str, country: str):
    """Fetch weather from wttr.in as reliable fallback."""
    loc_str = f"{city},{country}" if (city and country) else (city or country)
    encoded_loc = urllib.parse.quote(loc_str)
    url = f"https://wttr.in/{encoded_loc}?format=j1"
    req = urllib.request.Request(url, headers={"User-Agent": "curl/8.0"})

    with urllib.request.urlopen(req, timeout=4.0) as resp:
        raw = json.loads(resp.read().decode("utf-8"))
        cc = raw["current_condition"][0]
        weather_days = raw.get("weather", [{}])
        weather_day = weather_days[0]
        astro = weather_day.get("astronomy", [{}])[0]

        temp_c = str(cc.get("temp_C", "--"))
        temp_f = str(cc.get("temp_F", "--"))
        feels_c = str(cc.get("FeelsLikeC", temp_c))
        feels_f = str(round(float(feels_c) * 9 / 5 + 32)) if feels_c.replace("-", "").isdigit() else temp_f
        desc = cc.get("weatherDesc", [{}])[0].get("value", "Clear")
        humidity = str(cc.get("humidity", "--"))
        wind_kph = str(cc.get("windspeedKmph", "--"))
        wind_dir = str(cc.get("winddir16Point", "--"))
        pressure = str(cc.get("pressure", "--"))
        visibility = str(cc.get("visibility", "--"))
        uv_index = str(cc.get("uvIndex", "--"))
        code = str(cc.get("weatherCode", "113"))
        sunrise = str(astro.get("sunrise", "06:00 AM"))
        sunset = str(astro.get("sunset", "06:00 PM"))
        moon_phase = str(astro.get("moon_phase", "Waxing Gibbous"))

        cat = classify_condition(desc, code)
        day_progress = calculate_day_progress(sunrise, sunset)
        now_h = datetime.now().hour
        is_day = 6 <= now_h < 18

        location_display = f"{city}, {country}" if (city and country) else (city or country)
        summary_text = f"{temp_c}°C • {desc}"

        forecast_list = []
        for i, w in enumerate(weather_days):
            date_str = w.get("date", "")
            try:
                dt = datetime.strptime(date_str, "%Y-%m-%d")
                d_name = "Today" if i == 0 else ("Tomorrow" if i == 1 else dt.strftime("%a"))
                d_full = dt.strftime("%A")
                d_date = dt.strftime("%b %d")
            except Exception:
                d_name = f"Day {i+1}"
                d_full = d_name
                d_date = date_str

            hourly = w.get("hourly", [{}])
            mid_h = hourly[len(hourly) // 2] if hourly else {}
            h_desc = mid_h.get("weatherDesc", [{}])[0].get("value", desc)
            h_cat = classify_condition(h_desc)
            t_max_c = str(w.get("maxtempC", temp_c))
            t_min_c = str(w.get("mintempC", temp_c))
            t_max_f = str(w.get("maxtempF", temp_f))
            t_min_f = str(w.get("mintempF", temp_f))
            pop = int(mid_h.get("chanceofrain", "0"))

            forecast_list.append({
                "date": date_str,
                "display_date": d_date,
                "day": d_name,
                "day_full": d_full,
                "temp_max_C": t_max_c,
                "temp_min_C": t_min_c,
                "temp_max_F": t_max_f,
                "temp_min_F": t_min_f,
                "condition": h_desc,
                "weather_category": h_cat,
                "weather_code": str(mid_h.get("weatherCode", "113")),
                "pop": pop,
                "uv": int(w.get("uvIndex", 3)),
            })

        hourly_list = []
        raw_hours = []
        for wd in weather_days[:2]:
            raw_hours.extend(wd.get("hourly", []))
        for idx, slot in enumerate(raw_hours[:8]):
            hh = int(slot.get("time", "0")) // 100
            if idx == 0:
                lbl = "Now"
            elif hh == 0:
                lbl = "12 AM"
            elif hh < 12:
                lbl = f"{hh} AM"
            elif hh == 12:
                lbl = "12 PM"
            else:
                lbl = f"{hh - 12} PM"
            s_desc = slot.get("weatherDesc", [{}])[0].get("value", desc)
            s_cat = classify_condition(s_desc, str(slot.get("weatherCode", code)))
            hourly_list.append({
                "label": lbl,
                "temp_C": int(round(float(slot.get("tempC", temp_c) or 20))),
                "temp_F": int(round(float(slot.get("tempF", temp_f) or 68))),
                "condition": s_desc,
                "weather_category": s_cat,
                "weather_code": str(slot.get("weatherCode", "113")),
                "pop": int(slot.get("chanceofrain", "0") or 0),
                "is_day": 6 <= hh < 18,
            })

        return {
            "configured": True,
            "city": city,
            "country": country,
            "location": loc_display if "loc_display" in locals() else location_display,
            "text": summary_text,
            "temp_C": temp_c,
            "temp_F": temp_f,
            "feels_like_C": feels_c,
            "feels_like_F": feels_f,
            "condition": desc,
            "weather_category": cat,
            "weather_code": code,
            "humidity": humidity,
            "wind_speed": wind_kph,
            "wind_dir": wind_dir,
            "pressure": pressure,
            "visibility": visibility,
            "uv_index": uv_index,
            "sunrise": sunrise,
            "sunset": sunset,
            "moon_phase": moon_phase,
            "day_progress": day_progress,
            "is_day": is_day,
            "forecast_7days": forecast_list,
            "hourly": hourly_list,
            "timestamp": time.time()
        }


def make_offline_data(city: str, country: str):
    """Generate structured fallback data when network is unavailable."""
    c, co = _split_city_country(city, country)
    configured = bool(c or co)
    loc_display = f"{c}, {co}" if (c and co) else (c or co or "Location Not Set")
    cond = "Offline / Cache Unavailable" if configured else "Location Not Configured"
    text_str = f"20°C • Offline ({loc_display})" if configured else "Location Not Configured"
    days = ["Today", "Tomorrow", "Thu", "Fri", "Sat", "Sun", "Mon"]
    forecast = []
    for i, d in enumerate(days):
        forecast.append({
            "date": "",
            "display_date": "",
            "day": d,
            "day_full": d,
            "temp_max_C": "20",
            "temp_min_C": "12",
            "temp_max_F": "68",
            "temp_min_F": "54",
            "condition": "Partly Cloudy",
            "weather_category": "cloudy",
            "weather_code": "2",
            "pop": 10,
            "uv": 3,
        })

    return {
        "configured": configured,
        "offline": True,
        "city": c,
        "country": co,
        "location": loc_display,
        "text": text_str,
        "temp_C": "20",
        "temp_F": "68",
        "feels_like_C": "20",
        "feels_like_F": "68",
        "condition": cond,
        "weather_category": "cloudy",
        "weather_code": "2",
        "humidity": "50",
        "wind_speed": "10",
        "wind_dir": "N",
        "pressure": "1013",
        "visibility": "10",
        "uv_index": "3",
        "sunrise": "06:00 AM",
        "sunset": "06:00 PM",
        "moon_phase": "Waxing Gibbous",
        "day_progress": 0.5,
        "is_day": True,
        "forecast_7days": forecast,
        "hourly": [],
        "timestamp": time.time()
    }


def fetch_weather(city: str, country: str, persist_offline: bool = False):
    """Fetch live weather data from Open-Meteo with wttr.in and persistent same-city cache fallback."""
    c, co = _split_city_country(city, country)
    if not c and not co:
        data = make_offline_data("", "")
        data["offline"] = True
        return data

    try:
        data = fetch_open_meteo(c, co)
        data["offline"] = False
        save_weather_cache(data)
        return data
    except Exception:
        try:
            data = fetch_wttr(c, co)
            data["offline"] = False
            save_weather_cache(data)
            return data
        except Exception:
            # Reuse last known real weather for this city regardless of age during offline boot
            cached = get_cached_weather(max_age=None, city=c, country=co, allow_offline=False)
            if cached:
                stale_data = dict(cached)
                stale_data["offline"] = True
                stale_data["stale"] = True
                return stale_data
            data = make_offline_data(c, co)
            data["offline"] = True
            if persist_offline:
                save_weather_cache(data, overwrite_with_offline=False)
            return data


def _parse_location_args(args, idx: int):
    """Safely extract city and optional country after --set-location without swallowing flags."""
    c = ""
    co = ""
    if idx + 1 < len(args) and not args[idx + 1].startswith("--"):
        c = args[idx + 1].strip()
        if idx + 2 < len(args) and not args[idx + 2].startswith("--"):
            co = args[idx + 2].strip()
    return _split_city_country(c, co)


def main():
    force = "--force" in sys.argv
    as_json = "--json" in sys.argv

    # Check for set-location command
    if "--set-location" in sys.argv:
        idx = sys.argv.index("--set-location")
        c, co = _parse_location_args(sys.argv, idx)
        if not c and not co:
            print(json.dumps(make_offline_data("", "")) if as_json else "Location Not Configured")
            return
        save_location_config(c, co)
        data = fetch_weather(c, co, persist_offline=False)
        if not _is_offline_payload(data):
            resolved_city = (data.get("city") or c).strip()
            resolved_country = (data.get("country") or co).strip()
            if resolved_city and (resolved_city != c or (not co and resolved_country)):
                save_location_config(c or resolved_city, co or resolved_country)
        print(json.dumps(data) if as_json else data.get("text", ""))
        return

    city, country = load_location_config()

    if "--city" in sys.argv:
        idx = sys.argv.index("--city")
        if idx + 1 < len(sys.argv):
            city = sys.argv[idx + 1]
    if "--country" in sys.argv:
        idx = sys.argv.index("--country")
        if idx + 1 < len(sys.argv):
            country = sys.argv[idx + 1]

    city, country = _split_city_country(city, country)

    data = None
    if not force:
        cached = get_cached_weather(CACHE_TTL, city=city, country=country, allow_offline=False)
        if cached and cached.get("forecast_7days"):
            data = cached
            if not LOCAL_CACHE_FILE.exists():
                save_weather_cache(data)

    if not data:
        data = fetch_weather(city, country)

    if as_json:
        print(json.dumps(data))
    else:
        print(data.get("text", "Weather Not Set"))


if __name__ == "__main__":
    main()

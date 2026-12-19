#!/usr/bin/env python3
"""Print one JSON line for the wall whenever what it shows changes."""
import glob, json, os, sqlite3, subprocess, time
from datetime import datetime, timedelta

HOME = os.path.expanduser("~")
DB = f"{HOME}/.t3/userdata/statev2.sqlite"
NOTE = f"{HOME}/.local/state/omace/wall-note"
WALLPAPER = f"{HOME}/.local/state/omarchy/current/background"
SNAPSHOTS = f"{HOME}/Storage/backups/home/snapshots"
SHOWN = 4  # chats the wall has room for
LABELS = {"reasoning": "Thinking", "web_search": "Searching the web", "file_change": "Editing files"}

_prev_cpu = None


def clean(text, limit):
    text = " ".join(str(text or "").replace("*", "").replace("`", "").split())
    return text if len(text) <= limit else text[: limit - 1].rstrip() + "…"


def step(kind, payload):
    """A plain description of one step. Never the raw command."""
    if payload.get("description"):
        return clean(payload["description"], 90)
    return LABELS.get(kind, "")


def agents():
    out = {"active": [], "total": 0, "last": "", "today": 0}
    with sqlite3.connect(f"file:{DB}?mode=ro", uri=True, timeout=1) as db:
        midnight = datetime.now().replace(hour=0, minute=0, second=0, microsecond=0)
        since = datetime.fromtimestamp(midnight.timestamp() - time.localtime().tm_gmtoff).isoformat()
        out["today"] = db.execute(
            "select count(*) from orchestration_v2_projection_runs where requested_at >= ?", (since,)).fetchone()[0]
        rows = db.execute(
            "select r.run_id, r.requested_at, t.title, exists(select 1"
            " from orchestration_v2_projection_runtime_requests q"
            " where q.thread_id = r.thread_id and q.resolved_at is null and q.status = 'pending') as needs_owner"
            " from orchestration_v2_projection_runs r"
            " join orchestration_v2_projection_threads t using (thread_id)"
            " where r.completed_at is null and r.status in ('running', 'starting', 'waiting')"
            " and t.deleted_at is null order by needs_owner desc, r.requested_at desc").fetchall()
        out["total"] = len(rows)
        for run, started, title, waiting in rows[:SHOWN]:
            steps = []
            for kind, payload in db.execute(
                "select type, payload_json from orchestration_v2_projection_turn_items"
                " where run_id = ? order by ordinal desc limit 24", (run,)):
                text = step(kind, json.loads(payload))
                # "Thinking" only says something while it is the current step.
                if text and text not in steps and not (steps and kind == "reasoning"):
                    steps.append(text)
            out["active"].append({"title": clean(title, 34), "started": started, "waiting": bool(waiting), "steps": steps[:5]})
        row = db.execute(
            "select t.title from orchestration_v2_projection_runs r"
            " join orchestration_v2_projection_threads t using (thread_id)"
            " where r.completed_at is not null and t.deleted_at is null"
            " order by r.completed_at desc limit 1").fetchone()
        out["last"] = clean(row[0], 60) if row else ""
    return out


def number(path):
    with open(path) as f:
        return int(f.read())


def read_cpu_pct():
    global _prev_cpu
    with open("/proc/stat") as f:
        parts = [int(x) for x in f.readline().split()[1:8]]
    idle = parts[3] + parts[4]
    total = sum(parts)
    if _prev_cpu is None:
        _prev_cpu = (idle, total)
        # Fallback to 1-min load ratio on very first sample
        load1 = os.getloadavg()[0]
        cpus = os.cpu_count() or 1
        return min(100, round(load1 / cpus * 100))
    d_idle = idle - _prev_cpu[0]
    d_total = total - _prev_cpu[1]
    _prev_cpu = (idle, total)
    if d_total <= 0:
        return 0
    return max(0, min(100, round((1.0 - d_idle / d_total) * 100)))


def read_uptime():
    try:
        secs = int(float(open("/proc/uptime").read().split()[0]))
    except (OSError, ValueError):
        return ""
    days, rem = divmod(secs, 86400)
    hours, rem = divmod(rem, 3600)
    mins = rem // 60
    if days > 0:
        return f"{days}d {hours}h"
    if hours > 0:
        return f"{hours}h {mins}m"
    return f"{mins}m"


def read_speaker():
    out = command("upower", "-d")
    if not out:
        return None
    name, pct = "", None
    for block in out.split("\n\n"):
        if "headset" not in block.lower() and "audio" not in block.lower():
            continue
        for line in block.splitlines():
            s = line.strip()
            if s.startswith("model:"):
                name = clean(s.split(":", 1)[1].strip(), 16)
            elif s.startswith("percentage:"):
                try:
                    pct = int(float(s.split(":", 1)[1].strip().rstrip("%")))
                except ValueError:
                    pass
        if pct is not None:
            return {"name": name or "Speaker", "pct": pct}
    return None


def machine():
    temps = [number(p) for name in glob.glob("/sys/class/hwmon/*/name")
             if open(name).read().strip() in ("coretemp", "k10temp")
             for p in glob.glob(os.path.dirname(name) + "/temp1_input")]
    fans = [number(p) for name in glob.glob("/sys/class/hwmon/*/name")
            if open(name).read().strip() in ("applesmc", "acer")
            for p in glob.glob(os.path.dirname(name) + "/fan1_input")]
    info = dict(line.split(":") for line in open("/proc/meminfo"))
    free = round(int(info["MemAvailable"].split()[0]) / 1048576, 1)
    st = os.statvfs("/")
    disk_free = round((st.f_bavail * st.f_frsize) / (1024 ** 3))
    backups = [os.path.getmtime(p) for p in glob.glob(SNAPSHOTS + "/*")]
    cpu = read_cpu_pct()
    fan = round(fans[0] / 50) * 50 if fans else None
    return {
        "cpu": cpu,
        "temp": round(temps[0] / 1000) if temps else None,
        "fan": fan,
        "free": free,
        "disk_free": disk_free,
        "uptime": read_uptime(),
        "battery": next((number(p) for p in glob.glob("/sys/class/power_supply/BAT*/capacity")), None),
        "speaker": read_speaker(),
        "backup": int(max(backups) * 1000) if backups else None,
        "update": next_update(),
    }


def next_update():
    now = datetime.now()
    for days in range(8):
        at = (now + timedelta(days=days)).replace(hour=14, minute=0, second=0, microsecond=0)
        if at.weekday() in (0, 2, 4) and at > now:
            return int(at.timestamp() * 1000)


def command(*args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=10).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def weather():
    parts = [p.strip() for p in command("omarchy-weather-status").split("·")]
    temp = next((p.removeprefix("Temp").strip() for p in parts if p.startswith("Temp")), "")
    return {"icon": command("omarchy-weather-icon"), "temp": clean(temp, 12), "place": clean(parts[0], 40)} if temp else {}


def note():
    try:
        with open(NOTE) as f:
            return f.read(600).strip()
    except OSError:
        return ""


state, last, due = {"agents": {"active": [], "total": 0, "last": "", "today": 0}, "weather": {}, "machine": {}}, "", {}
while True:
    for key, read, every in (("agents", agents, 2), ("machine", machine, 8), ("weather", weather, 900)):
        if time.time() >= due.get(key, 0):
            due[key] = time.time() + every
            try:
                fresh = read()
            except (sqlite3.Error, OSError, ValueError, KeyError):
                continue  # keep showing the last good value
            if key == "weather" and not fresh:
                due[key] = time.time() + 60
                continue
            state[key] = fresh
    state["note"] = note()
    state["wallpaper"] = os.path.realpath(WALLPAPER)
    line = json.dumps(state)
    if line != last:
        print(line, flush=True)
        last = line
    time.sleep(2)

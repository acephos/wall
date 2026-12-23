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
OPEN = ["unknown", "playing", "testing"]  # what the owner may hear and wonder about: named before any build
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


_agents, _stamp = None, None


def agents():
    """What the chats are doing, read again only when T3 wrote something."""
    global _agents, _stamp
    stamp = [os.stat(p).st_mtime_ns if os.path.exists(p) else 0 for p in (DB, DB + "-wal")]
    if stamp != _stamp or _agents is None:
        _agents, _stamp = read_agents(), stamp
    return _agents


def read_agents():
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


def gpus():
    """Each graphics chip, the one in the processor first: how busy (percent) and how warm (°C)."""
    built_in, cards = [], []
    try:  # Intel: measured by omace-gpu.service, as reading it takes privileges
        if time.time() - os.path.getmtime("/run/omace-gpu/busy") < 30:
            built_in.append({"busy": number("/run/omace-gpu/busy"), "temp": next(sensors("applesmc", "temp", "TCGC"), None)})
    except (OSError, ValueError):
        pass
    for path in sorted(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent")):  # AMD
        card = os.path.dirname(path)
        try:
            temp = next((round(number(p) / 1000) for p in glob.glob(card + "/hwmon/*/temp1_input")), None)
            (cards if glob.glob(card + "/hwmon/*/fan1_input") else built_in).append({"busy": number(path), "temp": temp})
        except (OSError, ValueError):
            pass
    for vendor in glob.glob("/sys/class/drm/card?/device/vendor"):
        with open(vendor) as f:
            if f.read().strip() != "0x10de":
                continue
        with open(os.path.dirname(vendor) + "/power/runtime_status") as f:
            if f.read().strip() == "suspended":  # asking would wake it
                cards.append({"busy": 0, "temp": None})
                continue
        read = command("nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu", "--format=csv,noheader,nounits")
        try:  # some drivers give the temperature with decimals
            busy, temp = (round(float(v)) for v in read.split("\n")[0].split(","))
            cards.append({"busy": busy, "temp": temp})
        except ValueError:
            pass
        break
    return [{"kind": "igpu", **c} for c in built_in[:1]] + [{"kind": "dgpu", **c} for c in cards[:1]]


_disks = None


def disks():
    """Every disk, the system's first: how much of it is used, of how much, in GB, and how busy it was since the last look, in percent."""
    global _disks
    now, before = {}, _disks
    with open("/proc/diskstats") as f:
        for v in map(str.split, f):
            if os.path.exists(f"/sys/block/{v[2]}/device") and number(f"/sys/block/{v[2]}/size"):
                now[v[2]] = int(v[12])
    _disks = time.monotonic(), now
    used, first, low, seen = dict.fromkeys(now, 0), None, set(), set()
    with open("/proc/mounts") as f:
        places = [line.split()[:3] for line in f if line.startswith("/dev/")]
    for source, where, kind in places:
        if source in seen or kind == "squashfs":
            continue
        seen.add(source)
        part = os.path.basename(os.path.realpath(source))
        while under := os.listdir(f"/sys/block/{part}/slaves") if os.path.exists(f"/sys/block/{part}/slaves") else []:
            part = under[0]
        name = part if part in now else os.path.basename(os.path.dirname(os.path.realpath(f"/sys/class/block/{part}")))
        if name not in now:
            continue
        try:
            st = os.statvfs(where.replace("\\040", " "))
        except OSError:
            continue
        used[name] += (st.f_blocks - st.f_bfree) * st.f_frsize
        if where == "/":
            first = name
        if where != "/boot" and st.f_bavail * st.f_frsize < 10e9:
            low.add(name)
    try:  # what lies beside Linux, such as Windows, is measured by a small service of ours at the start
        with open("/run/disk-space.json") as f:
            for part, its in json.load(f).items():
                name = next((d for d in now if os.path.exists(f"/sys/block/{d}/{part}")), None)
                if name and f"/dev/{part}" not in seen:
                    used[name] += its["used"]
    except (OSError, ValueError):
        pass
    out = []
    for d in sorted(now, key=lambda d: (d != first, d)):
        usb = "/usb" in os.path.realpath(f"/sys/block/{d}")
        out.append({"kind": "usb" if usb else "hdd" if number(f"/sys/block/{d}/queue/rotational") else "ssd",
                    "used": round(used[d] / 1e9), "size": round(number(f"/sys/block/{d}/size") * 512 / 1e9), "low": d in low,
                    "busy": min(100, round((now[d] - before[1].get(d, now[d])) / (_disks[0] - before[0]) / 10)) if before else None})
    return out


def sensors(chip, kind, label=None):
    """Readings of one chip in order: temperatures in °C, fans in rpm to the nearest 50."""
    for name in glob.glob("/sys/class/hwmon/*/name"):
        with open(name) as f:
            if f.read().strip() != chip:
                continue
        for path in sorted(glob.glob(os.path.dirname(name) + f"/{kind}[0-9]*_input")):
            try:
                if label:
                    with open(path.replace("_input", "_label")) as f:
                        if f.read().strip() != label:
                            continue
                value = number(path)
            except (OSError, ValueError):
                continue
            yield round(value / 1000) if kind == "temp" else round(value / 50) * 50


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


_speaker, _speaker_due = None, 0


def speaker():
    global _speaker, _speaker_due
    if time.time() >= _speaker_due:
        _speaker, _speaker_due = read_speaker(), time.time() + 60
    return _speaker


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
    temps = [*sensors("coretemp", "temp"), *sensors("k10temp", "temp")]
    fans = [*sensors("applesmc", "fan"), *sensors("acer", "fan")]  # Acer lists the processor's first, then the graphics'
    info = dict(line.split(":") for line in open("/proc/meminfo"))
    free = round(int(info["MemAvailable"].split()[0]) / 1048576, 1)
    backups = [os.path.getmtime(p) for p in glob.glob(SNAPSHOTS + "/*")]
    cpu = read_cpu_pct()
    return {
        "cpu": cpu,
        "temp": temps[0] if temps else None,
        "fans": fans[:2],
        "free": free,
        "disks": disks(),
        "gpus": gpus(),
        "uptime": read_uptime(),
        "battery": next((number(p) for p in glob.glob("/sys/class/power_supply/BAT*/capacity")), None),
        "speaker": speaker(),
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


def work():
    """Builds and other long jobs that run here, from the file their queue keeps (see docs/how-it-works.md)."""
    try:
        with open(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}") + "/duo/now.json") as f:
            told = json.load(f)
        now = time.time() * 1000
        jobs = [{"name": clean(j["name"], 28), "kind": j["kind"], "began": int(j["began"]), "expect": int(j["expect"]),
                 "by": clean(j.get("by"), 28)}
                for j in told["jobs"] if (now - j["began"] > 2500 or j["kind"] in OPEN) and os.path.exists(f"/proc/{int(j['pid'])}")]
        end = told.get("ended")
        # Short ones come and go unseen
        if end and (end["at"] - end["began"] < 10_000 or now - end["at"] > 60_000):
            end = None
        return {"jobs": sorted(jobs, key=lambda j: (OPEN.index(j["kind"]) if j["kind"] in OPEN else 9, j["began"]))[:4],
                "ended": end and {"name": clean(end["name"], 28), "at": int(end["at"]), "ok": end["ok"] is True}}
    except (OSError, ValueError, KeyError, TypeError):
        return {"jobs": [], "ended": None}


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
    state["work"] = work()
    state["wallpaper"] = os.path.realpath(WALLPAPER)
    line = json.dumps(state)
    if line != last:
        print(line, flush=True)
        last = line
    time.sleep(2)

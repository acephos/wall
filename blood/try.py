#!/usr/bin/env python3
"""Tries the reader on a pretend home: how fast it reacts, and what it makes of rough handling.  try.py [READER...]"""
import json, os, select, shutil, sqlite3, subprocess, sys, tempfile, time
cmd = sys.argv[1:] or [os.path.join(os.path.dirname(os.path.abspath(__file__)), "../bin/wall"), "watch"]
top = tempfile.mkdtemp(prefix="feed-")
home, run = top + "/home", top + "/run"
data, state, current = home + "/.t3/userdata", home + "/.local/state/omace", home + "/.local/state/omarchy/current"
for d in (data, state, current, run + "/duo"): os.makedirs(d)
T = "orchestration_v2_projection_"
path = data + "/statev2.sqlite"


def fresh():
    db = sqlite3.connect(path, isolation_level=None)
    db.executescript(f"""pragma journal_mode=wal;
    create table {T}runs(run_id text primary key, thread_id text, status text, requested_at text, completed_at text);
    create table {T}threads(thread_id text primary key, title text, deleted_at text);
    create table {T}runtime_requests(id integer primary key, thread_id text, status text, resolved_at text);
    create table {T}turn_items(id integer primary key, run_id text, ordinal int, type text, payload_json text);
    create index {T}turn_items_run_ordinal_idx on {T}turn_items(run_id, ordinal);""")
    db.execute(f"insert into {T}threads values('t', 'A *chat* with a very long title that must be cut', null)")
    db.execute(f"insert into {T}runs values('r', 't', 'running', ?, null)", (time.strftime("%Y-%m-%dT%H:%M:%S.000Z", time.gmtime()),))
    return db


def put(name, text):
    with open(name + ".new", "w") as f: f.write(text)
    os.replace(name + ".new", name)


db = fresh()
p = subprocess.Popen(cmd, stdout=subprocess.PIPE, env={**os.environ, "HOME": home, "XDG_RUNTIME_DIR": run})
got, left, took = {}, b"", []


def until(want, what, most=12.0):
    """Waits for a line that has what we want and tells how long that took."""
    global got, left
    start = time.perf_counter()
    while True:
        if got and want(got):
            t = (time.perf_counter() - start) * 1000
            took.append(t)
            return print(f"{t:8.1f} ms  {what}")
        rest = most - (time.perf_counter() - start)
        if rest <= 0 or not select.select([p.stdout], [], [], rest)[0]:
            print("  FAILED   ", what, json.dumps(got)[:600]); p.kill(); sys.exit(1)
        more = os.read(p.stdout.fileno(), 1 << 20)
        if not more: print("  ENDED    ", what, p.wait()); sys.exit(1)
        *lines, left = (left + more).split(b"\n")
        for line in lines: got = json.loads(line)


def item(n, kind, **payload): db.execute(f"insert into {T}turn_items(run_id, ordinal, type, payload_json) values('r', ?, ?, ?)", (n, kind, json.dumps(payload)))
steps = lambda g: g["agents"]["active"] and g["agents"]["active"][0]["steps"]
now = lambda: round(time.time() * 1000)

until(lambda g: g["agents"]["total"] == 1, "first line, with the chat")
assert got["agents"]["active"][0]["title"] == "A chat with a very long title tha…", got["agents"]
assert got["agents"]["today"] == 1 and got["work"] == {"jobs": [], "ended": None}
time.sleep(1); item(1, "command_execution", description='Say "hi" \\ to\tthe\nworld … `x`')
until(lambda g: steps(g) == ['Say "hi" \\ to the world … x'], "a step")
time.sleep(1); item(2, "reasoning")
until(lambda g: steps(g)[0] == "Thinking", "thinking")
time.sleep(1); item(3, "file_change"); item(4, "dynamic_tool", output="y" * 300000); item(5, "x", description="z" * 200)
until(lambda g: steps(g) == ["z" * 89 + "…", "Editing files", 'Say "hi" \\ to the world … x'], "three at once, one of them huge")
for i in range(40): item(6 + i, "x", description=f"step {i}"); time.sleep(0.02)
until(lambda g: steps(g)[0] == "step 39", "the last of forty in a row")
time.sleep(1); db.execute(f"insert into {T}runtime_requests(thread_id, status) values('t', 'pending')")
until(lambda g: g["agents"]["active"][0]["waiting"], "a question to the owner")
put(state + "/wall-note", "  hello\n*there* é  "); until(lambda g: g["note"] == "hello\n*there* é", "a note")
with open(state + "/wall-note", "w") as f: f.write("é" * 700)
until(lambda g: g["note"] == "é" * 600, "a long note, written in place")
os.unlink(state + "/wall-note"); until(lambda g: g["note"] == "", "the note is gone")
open(top + "/a b.png", "w"); os.symlink(top + "/a b.png", current + "/new"); os.rename(current + "/new", current + "/background")
until(lambda g: g["wallpaper"] == top + "/a b.png", "a wallpaper")
job = lambda kind, began, pid=os.getpid(): {"name": "n", "kind": kind, "pid": pid, "began": began, "expect": 9, "by": "me"}
put(run + "/duo/now.json", json.dumps({"jobs": [job("testing", now())], "ended": None})); until(lambda g: len(g["work"]["jobs"]) == 1, "a test starts")
put(run + "/duo/now.json", json.dumps({"jobs": [job("running", now())], "ended": None})); until(lambda g: not g["work"]["jobs"], "a build starts, not shown yet")
until(lambda g: g["work"]["jobs"], "and shown after 2.5 s"); assert 2300 < took[-1] < 2700, took[-1]
put(run + "/duo/now.json", json.dumps({"jobs": [], "ended": {"name": "n", "began": now() - 90000, "at": now() - 57000, "ok": False}}))
until(lambda g: g["work"]["ended"] == {"name": "n", "at": g["work"]["ended"] and g["work"]["ended"]["at"], "ok": False}, "a build failed")
until(lambda g: not g["work"]["ended"], "and is forgotten a minute later"); assert 2500 < took[-1] < 3500, took[-1]
child = subprocess.Popen(["sleep", "99"])
put(run + "/duo/now.json", json.dumps({"jobs": [job("playing", 1, child.pid)], "ended": None})); until(lambda g: g["work"]["jobs"], "a sound")
child.kill(); until(lambda g: not g["work"]["jobs"], "whoever made it was killed")
spent = lambda: int(open(f"/proc/{p.pid}/schedstat").read().split()[0]) / 1e6
before = spent(); time.sleep(2); used = spent() - before; print(f"{used:8.1f} ms  of processor time in 2 s with a dead job not cleared away"); assert used < 50; child.wait()
for bad in ("", "{", "[]", '{"jobs": 3}', '{"jobs":[{"name":null,"pid":"x"}],"ended":{"at":"x"}}', "\0\xff", "9" * 99999):
    put(run + "/duo/now.json", bad)
put(run + "/duo/now.json", json.dumps({"jobs": [job("playing", 1)], "ended": None})); until(lambda g: g["work"]["jobs"], "after broken files")
shutil.rmtree(run + "/duo"); os.makedirs(run + "/duo"); put(run + "/duo/now.json", '{"jobs":[],"ended":null}')
until(lambda g: not g["work"]["jobs"], "the job folder was made anew")
time.sleep(1); put(run + "/duo/now.json", json.dumps({"jobs": [job("playing", 1)], "ended": None})); until(lambda g: g["work"]["jobs"], "and is watched again", 20)
item(90, "x", description="broken"); db.execute(f"update {T}turn_items set payload_json = '{{' where ordinal = 90"); time.sleep(1)
db.execute(f"delete from {T}turn_items where ordinal = 90"); item(91, "x", description="after a broken row")
until(lambda g: steps(g)[0] == "after a broken row", "a broken row")
db.close(); db = sqlite3.connect(path, isolation_level=None); item(92, "x", description="T3 is back")
until(lambda g: steps(g)[0] == "T3 is back", "T3 restarted")
db.close()
for end in ("", "-wal", "-shm"):
    if os.path.exists(path + end): os.unlink(path + end)
db = fresh(); item(1, "x", description="a new database")
until(lambda g: steps(g) == ["a new database"], "the database was replaced")
p.stdout.close(); start = time.time(); put(state + "/wall-note", "bye")
try: p.wait(12); print(f"{(time.time() - start) * 1000:8.1f} ms  ends when nobody listens any more")
except subprocess.TimeoutExpired: print("  FAILED    goes on without a listener"); p.kill(); sys.exit(1)
shutil.rmtree(top)

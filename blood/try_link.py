#!/usr/bin/env python3
"""Tries the link between two walls, and with an older helper if one is given: every pairing must tell the walls the same.  try_link.py [OLDER].  Needs port 7669 free, so run it where no main wall runs."""
import json, os, queue, random, socket, subprocess, sys, threading, time
here = os.path.dirname(os.path.abspath(__file__))
NEW, OLD, PORT = [here + "/../bin/wall"], sys.argv[1:] or [here + "/../bin/wall"], 17667


class Wall:
    def __init__(self, cmd, *mode):
        self.p = subprocess.Popen([*cmd, *mode], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.q = queue.Queue(); self.all = []
        threading.Thread(target=self.read, daemon=True).start()

    def read(self):
        for line in self.p.stdout: self.q.put((time.perf_counter(), json.loads(line)))

    def tell(self, message):
        raw = message if isinstance(message, bytes) else json.dumps(message).encode()
        self.p.stdin.write(raw + b"\n"); self.p.stdin.flush()

    def wait(self, want, what, most=6):
        end = time.time() + most
        while time.time() < end:
            try: at, got = self.q.get(timeout=max(0.01, end - time.time()))
            except queue.Empty: break
            self.all.append(got)
            if want(got): return at, got
        raise SystemExit(f"FAILED: {what}; last {json.dumps(self.all[-2:])[:900]}")

    def stop(self): self.p.kill(); self.p.wait()


def state(n, **more):
    return {"shown": True, "busy": n, "waiting": 200, "look": "  prism  long name that is cut", "ready": "https://x/ y", "news": {"at": 1797939018404.7, "kind": 9, "x": -4},
            "jobs": [{"name": "a \"job\" * `é` " * 9, "kind": "building", "began": n, "expect": 1e99, "by": "me", "pid": 3}] * 6, "failed": None, "evil": "x",
            "music": {"title": "T\u2003é\n🎵" * 90, "artist": None, "art": "http://no", "artAt": 5, "playing": True, "length": "", "began": 1797939018404, "at": 1.9, "lyrics": "synced text",
                      "lines": [{"at": 1.5, "text": "la", "words": [[1, 2], [3.9, 999]]}, {}]}} | more


def pair(a, b, name):
    random.seed(4)
    main = Wall(a, "listen", "127.0.0.1", str(PORT), "127.0.0.1"); time.sleep(0.3)
    main.tell(state(1)); main.tell({"lyrics": {"key": "k", "lines": [{"at": i, "text": "word " * 20, "rom": "r", "end": i + 1, "words": [[j, j] for j in range(70)]} for i in range(450)]}})
    side = Wall(b, "call", "127.0.0.1", str(PORT))
    seen = []
    words = side.wait(lambda g: "lyrics" in g, "words on joining")[1]; assert len(words["lyrics"]["lines"]) == 400 and len(words["lyrics"]["lines"][0]["words"]) == 60
    first = side.wait(lambda g: g.get("linked") and g["busy"] == 1, "state on joining")[1]; seen += [words, {k: v for k, v in first.items() if k not in ("ms", "skew")}]
    side.tell(state(3, music=None, jobs=None, news=7)); got = main.wait(lambda g: g.get("linked") and g["busy"] == 3, "the other way")[1]; seen.append({k: v for k, v in got.items() if k not in ("ms", "skew")})
    took = []
    for i in range(60):
        time.sleep(random.random() / 50); at = time.perf_counter(); main.tell(state(i % 90 + 5)); took.append(side.wait(lambda g: g.get("busy") == i % 90 + 5, f"state {i}")[0] - at)
    beats = []
    for i in range(60):
        time.sleep(random.random() / 50); at = time.perf_counter(); main.tell({"beats": [{"at": i, "beat": [300, -1, 5.5] * 6}] * 6, "began": 7, "delay": 9999}); t, g = side.wait(lambda g: "beats" in g, "beats"); beats.append(t - at)
    seen.append(g | {"beats": [b | {"at": 0} for b in g["beats"]]})
    main.tell({"set_look": "mercury", "at": 1797939018404}); seen.append(side.wait(lambda g: "set_look" in g, "a look")[1])
    looks = []
    with socket.create_connection(("127.0.0.1", 7669)) as c:
        f = c.makefile("rb")
        for said, look in ((b"L calm\n", "calm"), (b"look eyes\n", "eyes"), (b"ribbons\n", "ribbons"), (b'{"set_look": "prism"}\n', "prism"), (b"nonsense\n\nL synapse\n", "synapse")) * 5:
            at = time.perf_counter(); c.sendall(said); assert f.readline() == f"OK {look}\n".encode(); looks.append(main.wait(lambda g: g.get("set_look") == look, look)[0] - at)
    for bad in (b"{", b"[]", b"7", b'{"beats": 3}', b'{"beats":[{"at":"x"}]}', b'{"lyrics": 5}', b"\xff\xfe\x00", b"", b"[" * 5000): main.tell(bad)
    for _ in range(5): # knocking with rubbish must not cost the wall its link for longer than it takes to join again
        with socket.create_connection(("127.0.0.1", 7669)) as c: c.sendall(os.urandom(3000) + b"\n")
    main.tell(state(77)); g = side.wait(lambda g: g.get("busy") == 77, "after rubbish")[1]; assert abs(g["skew"]) <= 6, g
    with socket.create_connection(("127.0.0.1", PORT)) as c: c.sendall(b'{"state": {"busy": 50}, "at": 1}\n{"back": "x"}\n' + os.urandom(100) + b"\n"); time.sleep(0.2)
    main.tell(state(78)); side.wait(lambda g: g.get("busy") == 78, "after a stranger took the line", 9)
    main.stop(); at = time.time(); side.wait(lambda g: g.get("linked") is False, "the main wall went away"); gone = time.time() - at
    main = Wall(a, "listen", "127.0.0.1", str(PORT), "127.0.0.1"); main.tell(state(9)); side.wait(lambda g: g.get("linked") and g["busy"] == 9, "and came back", 9); back = time.time() - at
    main.wait(lambda g: g.get("linked"), "both know")
    os.kill(main.p.pid, 19); at = time.time(); side.wait(lambda g: g.get("linked") is False, "it froze", 12); froze = time.time() - at; os.kill(main.p.pid, 18)
    side.wait(lambda g: g.get("linked"), "and thawed", 9)
    mid = lambda v: f"{sorted(v)[len(v) // 2] * 1000:.2f}/{max(v) * 1000:.1f}"
    size = lambda w: next(int(l.split()[1]) for l in open(f"/proc/{w.p.pid}/smaps_rollup") if l.startswith("Private_Dirty"))
    cpu = lambda w: int(open(f"/proc/{w.p.pid}/schedstat").read().split()[0]) / 1e6
    print(f"{name:12} at first {first['ms']} ms, skew {first['skew']}; state {mid(took)} ms, beats {mid(beats)}, a look {mid(looks)} (middle/worst); gone {gone:.2f} s, back {back:.1f}, frozen {froze:.1f}; own memory {size(main)}/{size(side)} kB, processor {cpu(side):.0f} ms")
    for w in (main, side): w.p.stdin.close(); w.p.wait(3)
    return seen


results = [pair(a, b, n) for a, b, n in ((OLD, OLD, "old - old"), (NEW, NEW, "new - new"), (NEW, OLD, "new - old"), (OLD, NEW, "old - new"))]
for n, r in enumerate(results[1:]):
    for x, y in zip(results[0], r):
        if x != y:
            for k in x:
                if x[k] != y.get(k): print("DIFFERENT", n, k, json.dumps(x[k])[:500], "\n   ", json.dumps(y.get(k))[:500])
            sys.exit(1)
print("all four tell their walls the same")

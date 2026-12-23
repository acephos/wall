#!/usr/bin/env python3
"""Keep this wall in touch with the one on the other machine, plus an instant
local control socket (127.0.0.1:7669 in listen mode) for sub-millisecond wall
look switches from apportd.

link.py listen ADDRESS PORT PEER    link.py call PEER PORT
Our state arrives as JSON lines on stdin; what we know of the other wall (and
instant local look overrides) is printed as JSON lines. Closing stdin ends it.
"""
import json, socket, sys, threading, time

EVERY, SILENT, RETRY, LIMIT = 2, 8, 3, 400_000
CTRL_PORT = 7669
VALID_LOOKS = {"calm", "eyes", "ribbons", "clockwork", "prism", "mercury", "tectonic", "synapse", "arcade"}
mine, peer, pings = {}, {}, []
words = None   # our song's words, sent once for each song and again to a new connection
clocks = []    # (how long the answer took, how far their clock is ahead), in ms
current = None  # the connection to the other wall
shown = None
changed = threading.Event()
sending, telling = threading.Lock(), threading.Lock()
GONE = {"shown": False, "busy": 0, "waiting": 0, "look": "", "ready": "", "news": None, "music": None, "jobs": [], "failed": ""}


def text(value, limit):
    return " ".join(str(value or "").split())[:limit]


def number(value, most):
    return int(min(max(float(value or 0), 0), most))


def verse(line):
    return {"at": number(line.get("at"), 1e8), "text": text(line.get("text"), 300), "rom": text(line.get("rom"), 300),
            "end": number(line.get("end"), 1e8),
            "words": [[number(at, 1e8), number(place, 300)] for at, place in (line.get("words") or [])[:60]]}


def checked(state):
    """Only the fields the wall draws, with the shapes it expects."""
    out = {"shown": state.get("shown") is True, "busy": number(state.get("busy"), 99),
           "waiting": number(state.get("waiting"), 99), "look": text(state.get("look"), 16), "news": None, "music": None}
    ready = text(state.get("ready"), 500)  # the cover the other wall has loaded
    out["ready"] = ready if ready.startswith("https://") else ""
    news = state.get("news")
    if isinstance(news, dict):
        out["news"] = {"at": number(news.get("at"), 1e14), "kind": number(news.get("kind"), 2), "x": number(news.get("x"), 1e4)}
    out["jobs"] = [{"name": text(job.get("name"), 28), "kind": text(job.get("kind"), 9), "began": number(job.get("began"), 1e14),
                    "expect": number(job.get("expect"), 1e9), "by": text(job.get("by"), 28)} for job in (state.get("jobs") or [])[:4]]
    out["failed"] = text(state.get("failed"), 28)
    music = state.get("music")
    if isinstance(music, dict):
        art = text(music.get("art"), 500)
        out["music"] = {"title": text(music.get("title"), 120), "artist": text(music.get("artist"), 120),
                        "art": art if art.startswith("https://") else "", "artAt": number(music.get("artAt"), 1e14),
                        "playing": music.get("playing") is True, "length": number(music.get("length"), 1e8),
                        # While playing, when the song began by the clock; paused, how far in it is.
                        "began": number(music.get("began"), 1e14), "at": number(music.get("at"), 1e8),
                        "lyrics": text(music.get("lyrics"), 8),
                        "lines": [verse(line) for line in (music.get("lines") or [])[:400]]}
    return out


def lyrics(message):
    told = message.get("lyrics") or {}
    return {"lyrics": {"key": text(told.get("key"), 300), "lines": [verse(line) for line in (told.get("lines") or [])[:400]]}}


def beats(message):
    """Moments of the music, when its song began and how late the speaker is."""
    return {"beats": [{"at": number(one["at"], 1e14), "beat": [number(level, 100) for level in one["beat"][:13]]} for one in message["beats"][:4]],
            "began": number(message.get("began"), 1e14), "delay": number(message.get("delay"), 2000)}


def say(message):
    with telling:
        print(json.dumps(message), flush=True)


def tell(linked):
    global shown
    ms = sorted(pings)[len(pings) // 2] if pings else 0
    # Small changes in the delay are not worth a redraw.
    if shown and shown["linked"] and linked and abs(shown["ms"] - ms) <= max(3, shown["ms"] * 0.4):
        ms = shown["ms"]
    skew = round(min(clocks)[1]) if clocks else 0
    if shown and abs(shown["skew"] - skew) <= 4:
        skew = shown["skew"]
    now = {"linked": linked, "ms": ms if linked else 0, "skew": skew, **(peer if linked else GONE)}
    if now != shown:
        shown = now
        say(now)


def send(connection, message):
    try:
        with sending:
            connection.sendall((json.dumps(message) + "\n").encode())
    except OSError:
        end(connection)


def end(connection):
    """Wake whoever reads from it; they close it."""
    try:
        connection.shutdown(socket.SHUT_RDWR)
    except OSError:
        pass


def keep(connection):
    told = None
    if words:
        send(connection, words)
    while connection is current:
        # Lyrics make the state long, so it goes only when it changed.
        changed.clear()
        state = mine
        send(connection, {"at": time.monotonic(), **({} if told is state else {"state": state})})
        told = state
        changed.wait(EVERY)


def talk(connection):
    """Until it ends, falls silent or another connection takes its place."""
    global peer, current
    before, current = current, connection
    if before:
        end(before)
    pings.clear()
    clocks.clear()
    peer = GONE
    connection.settimeout(SILENT)
    connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    threading.Thread(target=keep, args=(connection,), daemon=True).start()
    try:
        lines = connection.makefile("rb")
        while (line := lines.readline(LIMIT)) and connection is current:
            message = json.loads(line)
            if "beats" in message:
                say(beats(message))
                continue
            if "lyrics" in message:
                say(lyrics(message))
                continue
            if "set_look" in message:
                lk = text(message.get("set_look"), 16)
                if lk in VALID_LOOKS:
                    say({"set_look": lk, "at": number(message.get("at"), 1e14)})
                continue
            if "back" in message:
                took = (time.monotonic() - float(message["back"])) * 1000
                pings.append(round(took))
                del pings[:-7]
                # The quickest answers tell best what their clock said halfway.
                clocks.append((took, float(message["clock"]) - (time.time() * 1000 - took / 2)))
                del clocks[:-20]
            else:
                if "state" in message:
                    peer = checked(message["state"])
                send(connection, {"back": message["at"], "clock": time.time() * 1000})
            if pings:
                tell(True)
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        pass
    if connection is current:
        current = None
        changed.set()
        tell(False)
    end(connection)
    connection.close()


def handle_ctrl(conn):
    """Sub-millisecond local control channel from apportd daemon on omace."""
    try:
        conn.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
        lines = conn.makefile("rb")
        for line in lines:
            raw = line.decode("utf-8", "ignore").strip()
            if not raw:
                continue
            if raw.startswith("{"):
                msg = json.loads(raw)
                lk = text(msg.get("set_look") or msg.get("look"), 16)
            else:
                parts = raw.split()
                lk = parts[1] if len(parts) >= 2 and parts[0] in ("L", "look") else raw
            if lk in VALID_LOOKS:
                # The main wall names a moment a little ahead and tells the other wall, so both change together
                say({"set_look": lk})
                try:
                    conn.sendall(f"OK {lk}\n".encode())
                except OSError:
                    break
    except (OSError, ValueError):
        pass
    finally:
        try:
            conn.close()
        except OSError:
            pass


def listen_ctrl():
    while True:
        try:
            with socket.create_server(("127.0.0.1", CTRL_PORT), reuse_port=False) as server:
                while True:
                    conn, _ = server.accept()
                    threading.Thread(target=handle_ctrl, args=(conn,), daemon=True).start()
        except OSError:
            time.sleep(1)


def listen(address, port, allowed):
    threading.Thread(target=listen_ctrl, daemon=True).start()
    while True:
        try:
            with socket.create_server((address, port)) as server:
                while True:
                    connection, (who, *_) = server.accept()
                    if who == allowed:
                        threading.Thread(target=talk, args=(connection,), daemon=True).start()
                    else:
                        connection.close()
        except OSError:  # Tailscale is not up yet
            time.sleep(RETRY)


def call(address, port):
    while True:
        try:
            talk(socket.create_connection((address, port), timeout=SILENT))
        except OSError:
            tell(False)
        time.sleep(RETRY)


def main():
    global mine, words
    mode, address, port, *rest = sys.argv[1:]
    threading.Thread(target=listen if mode == "listen" else call, args=(address, int(port), *rest), daemon=True).start()
    for line in sys.stdin.buffer:
        try:
            message = json.loads(line)
            if "beats" in message:
                if current:
                    send(current, beats(message))
                continue
            if "set_look" in message:
                if current:
                    send(current, {"set_look": text(message["set_look"], 16), "at": number(message.get("at"), 1e14)})
                continue
            if "lyrics" in message:
                words = lyrics(message)
                if current:
                    send(current, words)
                continue
            mine = checked(message)
            changed.set()
        except (ValueError, AttributeError, TypeError, KeyError):
            pass


main()

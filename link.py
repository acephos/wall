#!/usr/bin/env python3
"""Keep this wall in touch with the one on the other machine.

link.py listen ADDRESS PORT PEER    link.py call PEER PORT
Our state arrives as JSON lines on stdin; what we know of the other wall is
printed as JSON lines. Closing stdin ends it.
"""
import asyncio, json, sys, time

EVERY, SILENT, RETRY, LIMIT = 2, 8, 3, 400_000
mine, peer, pings = {}, {}, []
send_now = None  # sends a message to the other wall, while connected
shown = None
GONE = {"shown": False, "busy": 0, "news": None, "music": None}


def text(value, limit):
    return " ".join(str(value or "").split())[:limit]


def number(value, most):
    return int(min(max(float(value or 0), 0), most))


def verse(line):
    return {"at": number(line.get("at"), 1e8), "text": text(line.get("text"), 300), "rom": text(line.get("rom"), 300)}


def checked(state):
    """Only the fields the wall draws, with the shapes it expects."""
    out = {"shown": state.get("shown") is True, "busy": number(state.get("busy"), 99), "news": None, "music": None}
    news = state.get("news")
    if isinstance(news, dict):
        out["news"] = {"at": number(news.get("at"), 1e14), "kind": number(news.get("kind"), 2), "x": number(news.get("x"), 1e4)}
    music = state.get("music")
    if isinstance(music, dict):
        art = text(music.get("art"), 500)
        out["music"] = {"title": text(music.get("title"), 120), "artist": text(music.get("artist"), 120),
                        "art": art if art.startswith("https://") else "",
                        "playing": music.get("playing") is True, "length": number(music.get("length"), 1e8),
                        # While playing, when the song began by the clock; paused, how far in it is.
                        "began": number(music.get("began"), 1e14), "at": number(music.get("at"), 1e8),
                        "lyrics": text(music.get("lyrics"), 8),
                        "lines": [verse(line) for line in (music.get("lines") or [])[:400]]}
    return out


def beats(message):
    """One moment of the music: loudness in eight bands."""
    return {"beats": [{"at": number(one["at"], 1e14), "beat": [number(level, 100) for level in one["beat"][:8]]} for one in message["beats"][:4]]}


def tell(linked):
    global shown
    ms = sorted(pings)[len(pings) // 2] if pings else 0
    # Small changes in the delay are not worth a redraw.
    if shown and shown["linked"] and linked and abs(shown["ms"] - ms) <= max(3, shown["ms"] * 0.4):
        ms = shown["ms"]
    now = {"linked": linked, "ms": ms if linked else 0, **(peer if linked else GONE)}
    if now != shown:
        shown = now
        print(json.dumps(now), flush=True)


async def talk(reader, writer):
    global peer, send_now
    pings.clear()
    peer, told = GONE, None

    def send(message):
        writer.write((json.dumps(message) + "\n").encode())

    async def keep():
        nonlocal told
        while True:
            # Lyrics make the state long, so it goes only when it changed.
            send({"at": time.monotonic(), **({} if told is mine else {"state": mine})})
            told = mine
            await writer.drain()
            try:
                await asyncio.wait_for(changed.wait(), EVERY)
            except asyncio.TimeoutError:
                pass
            changed.clear()

    beating = asyncio.create_task(keep())
    send_now = send
    try:
        while line := await asyncio.wait_for(reader.readline(), SILENT):
            message = json.loads(line)
            if "beats" in message:
                print(json.dumps(beats(message)), flush=True)
                continue
            if "back" in message:
                pings.append(round((time.monotonic() - float(message["back"])) * 1000))
                del pings[:-7]
            else:
                if "state" in message:
                    peer = checked(message["state"])
                send({"back": message["at"]})
            if pings:
                tell(True)
    except (OSError, ValueError, KeyError, TypeError, AttributeError, asyncio.TimeoutError):
        pass
    finally:
        beating.cancel()
        if send_now is send:
            send_now = None
        writer.close()


async def listen(address, port, allowed):
    current = None

    async def arrived(reader, writer):
        nonlocal current
        if writer.get_extra_info("peername")[0] != allowed:
            writer.close()
            return
        if current:
            current.cancel()
        me = current = asyncio.current_task()
        try:
            await talk(reader, writer)
        finally:
            if current is me:
                current = None
                tell(False)

    while True:
        try:
            server = await asyncio.start_server(arrived, address, port, limit=LIMIT)
            await server.serve_forever()
        except OSError:  # Tailscale is not up yet
            await asyncio.sleep(RETRY)


async def call(address, port):
    while True:
        try:
            reader, writer = await asyncio.wait_for(asyncio.open_connection(address, port, limit=LIMIT), SILENT)
            await talk(reader, writer)
        except (OSError, asyncio.TimeoutError):
            pass
        tell(False)
        await asyncio.sleep(RETRY)


async def main():
    global mine, changed
    changed = asyncio.Event()
    stdin = asyncio.StreamReader(limit=LIMIT)
    await asyncio.get_running_loop().connect_read_pipe(lambda: asyncio.StreamReaderProtocol(stdin), sys.stdin)
    mode, address, port, *rest = sys.argv[1:]
    link = asyncio.create_task(listen(address, int(port), *rest) if mode == "listen" else call(address, int(port)))
    while line := await stdin.readline():
        try:
            message = json.loads(line)
            if "beats" in message:
                if send_now:
                    send_now(beats(message))
                continue
            mine = checked(message)
            changed.set()
        except (ValueError, AttributeError, TypeError, KeyError, OSError):
            pass
    link.cancel()


asyncio.run(main())

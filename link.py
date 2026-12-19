#!/usr/bin/env python3
"""Keep this wall in touch with the one on the other machine.

link.py listen ADDRESS PORT PEER    link.py call PEER PORT
Our state arrives as JSON lines on stdin; what we know of the other wall is
printed as JSON lines. Closing stdin ends it.
"""
import asyncio, json, sys, time

EVERY, SILENT, RETRY, LIMIT = 2, 8, 3, 8192
mine, peer, pings = {}, {}, []
shown = None


def text(value, limit):
    return " ".join(str(value or "").split())[:limit]


def checked(state):
    """Only the fields the wall draws, with the shapes it expects."""
    out = {"shown": state.get("shown") is True, "music": None}
    music = state.get("music")
    if isinstance(music, dict):
        art = text(music.get("art"), 500)
        out["music"] = {"title": text(music.get("title"), 120), "artist": text(music.get("artist"), 120),
                        "art": art if art.startswith("https://") else ""}
    return out


def tell(linked):
    global shown
    ms = sorted(pings)[len(pings) // 2] if pings else 0
    # Small changes in the delay are not worth a redraw.
    if shown and shown["linked"] and linked and abs(shown["ms"] - ms) <= max(3, shown["ms"] * 0.4):
        ms = shown["ms"]
    now = {"linked": linked, "ms": ms if linked else 0, **(peer if linked else {"shown": False, "music": None})}
    if now != shown:
        shown = now
        print(json.dumps(now), flush=True)


async def talk(reader, writer):
    global peer
    pings.clear()

    def send(message):
        writer.write((json.dumps(message) + "\n").encode())

    async def beat():
        while True:
            send({"at": time.monotonic(), "state": mine})
            await writer.drain()
            try:
                await asyncio.wait_for(changed.wait(), EVERY)
            except asyncio.TimeoutError:
                pass
            changed.clear()

    beating = asyncio.create_task(beat())
    try:
        while line := await asyncio.wait_for(reader.readline(), SILENT):
            message = json.loads(line)
            if "back" in message:
                pings.append(round((time.monotonic() - float(message["back"])) * 1000))
                del pings[:-7]
            else:
                peer = checked(message["state"])
                send({"back": message["at"]})
            if pings:
                tell(True)
    except (OSError, ValueError, KeyError, TypeError, AttributeError, asyncio.TimeoutError):
        pass
    finally:
        beating.cancel()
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
            mine = checked(json.loads(line))
            changed.set()
        except (ValueError, AttributeError):
            pass
    link.cancel()


asyncio.run(main())

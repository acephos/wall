#!/usr/bin/env python3
"""Fetch synced (or plain) lyrics for a single track and print one JSON object.

Uses fixed HTTPS endpoints (BetterLyrics, LRCLIB, lrc.red, YouTube Music) with strict size and
time bounds, plus a small bounded disk cache so repeated tracks load instantly.
"""
import concurrent.futures
import hashlib
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

USER_AGENT = "acephos-wall/1.0 (Omarchy Quickshell)"
CACHE_DIR = os.path.expanduser("~/.cache/acephos-wall-lyrics")
CACHE_MAX_FILES = 150
CACHE_TTL_FOUND = 30 * 86400
CACHE_TTL_NONE = 3600
MAX_BODY_BYTES = 512 * 1024
MAX_LINES = 500
MAX_LINE_CHARS = 240
HTTP_TIMEOUT = 4.5

BRACKET_RE = re.compile(r"\s*[\(\[\{][^\)\]\}]*[\)\]\}]\s*")
NON_ALNUM_RE = re.compile(r"[^\w\s]+", re.UNICODE)
LRC_STAMP_RE = re.compile(r"\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]")
VERSION_WORDS = {"live", "remix", "acoustic", "instrumental", "karaoke", "sped", "slowed", "reverb"}


def norm(s: str) -> str:
    s = (s or "").lower().strip()
    s = NON_ALNUM_RE.sub(" ", s)
    return " ".join(s.split())


def base_title(s: str) -> str:
    return norm(BRACKET_RE.sub(" ", s or ""))


def version_tags(s: str) -> set[str]:
    return set(norm(s).split()) & VERSION_WORDS


def artist_tokens(s: str) -> set[str]:
    parts = re.split(r"[,&/]|\bfeat\.?\b|\bft\.?\b|\bx\b", s or "", flags=re.IGNORECASE)
    out = set()
    for p in parts:
        n = norm(p)
        if len(n) >= 2:
            out.add(n)
    return out


def clean_line(s: str) -> str:
    s = " ".join((s or "").split())
    if len(s) > MAX_LINE_CHARS:
        s = s[: MAX_LINE_CHARS - 1].rstrip() + "…"
    return s


def http_get(url: str) -> bytes | None:
    if not url.startswith("https://"):
        return None
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, "Accept": "application/json, text/xml, */*"})
    try:
        with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as resp:
            if resp.status != 200:
                return None
            data = resp.read(MAX_BODY_BYTES + 1)
            if len(data) > MAX_BODY_BYTES:
                return None
            return data
    except (urllib.error.URLError, TimeoutError, OSError, ValueError):
        return None


def ttml_time_ms(val: str | None) -> int | None:
    if not val:
        return None
    val = val.strip()
    if val.endswith("ms"):
        try:
            return max(0, int(float(val[:-2])))
        except ValueError:
            return None
    if val.endswith("s"):
        try:
            return max(0, int(round(float(val[:-1]) * 1000)))
        except ValueError:
            return None
    parts = val.split(":")
    try:
        if len(parts) == 3:
            h, m, s = int(parts[0]), int(parts[1]), float(parts[2])
            return max(0, int(round((h * 3600 + m * 60 + s) * 1000)))
        if len(parts) == 2:
            m, s = int(parts[0]), float(parts[1])
            return max(0, int(round((m * 60 + s) * 1000)))
        return max(0, int(round(float(parts[0]) * 1000)))
    except ValueError:
        return None


def ttml_words(p) -> list:
    """When each word begins, as [ms, place in the cleaned text]."""
    raw, marks = [p.text or ""], []

    def walk(elem):
        for child in elem:
            begin = ttml_time_ms(child.attrib.get("begin"))
            if begin is not None and len(child) == 0:
                before = "".join(raw)
                place = len(" ".join(before.split())) + (1 if before[-1:].isspace() and before.strip() else 0)
                marks.append([begin, place])
            raw.append(child.text or "")
            walk(child)
            raw.append(child.tail or "")

    walk(p)
    return marks[:60] if len(marks) > 1 else []


def parse_ttml(xml_text: str, source: str) -> dict | None:
    try:
        root = ET.fromstring(xml_text)
    except ET.ParseError:
        return None

    untimed = any(k.lower().endswith("timing") and v.lower() == "none" for k, v in root.attrib.items())

    # Extract optional transliterations (romanised lyrics) keyed by line key.
    translit: dict[str, str] = {}
    for elem in root.iter():
        tag = elem.tag.split("}")[-1].lower()
        if tag == "transliteration":
            for t in elem.iter():
                if t.tag.split("}")[-1].lower() == "text":
                    key = next((v for k, v in t.attrib.items() if k.split("}")[-1].lower() in ("for", "key")), None)
                    if key:
                        txt = clean_line("".join(t.itertext()))
                        if txt:
                            translit[key] = txt

    body = next((c for c in root if c.tag.split("}")[-1].lower() == "body"), None)
    if body is None:
        return None

    lines = []
    synced = not untimed
    for p in body.iter():
        if p.tag.split("}")[-1].lower() != "p":
            continue
        text = clean_line("".join(p.itertext()))
        if not text:
            continue
        at_ms = ttml_time_ms(p.attrib.get("begin"))
        if at_ms is None:
            synced = False
            at_ms = 0
        key = next((v for k, v in p.attrib.items() if k.split("}")[-1].lower() == "key"), None)
        rom = translit.get(key, "") if key else ""
        if rom and rom.lower() == text.lower():
            rom = ""
        line = {"at": at_ms, "text": text, "rom": rom}
        if end := ttml_time_ms(p.attrib.get("end")):
            line["end"] = end
        if words := ttml_words(p):
            line["words"] = words
        lines.append(line)
        if len(lines) >= MAX_LINES:
            break

    if not lines:
        return None
    if synced:
        lines.sort(key=lambda x: x["at"])
    return {"status": "synced" if synced else "plain", "source": source, "lines": lines}


def parse_lrc(lrc_text: str, source: str) -> dict | None:
    lines = []
    for raw in (lrc_text or "").splitlines():
        raw = raw.strip()
        if not raw.startswith("["):
            continue
        stamps = list(LRC_STAMP_RE.finditer(raw))
        if not stamps:
            continue
        text = clean_line(raw[stamps[-1].end() :])
        if not text:
            continue
        for m in stamps:
            mins = int(m.group(1))
            secs = int(m.group(2))
            frac = m.group(3) or "0"
            if len(frac) == 1:
                ms = int(frac) * 100
            elif len(frac) == 2:
                ms = int(frac) * 10
            else:
                ms = int(frac[:3])
            at_ms = (mins * 60 + secs) * 1000 + ms
            lines.append({"at": at_ms, "text": text, "rom": ""})
            if len(lines) >= MAX_LINES:
                break
        if len(lines) >= MAX_LINES:
            break
    if not lines:
        return None
    lines.sort(key=lambda x: x["at"])
    return {"status": "synced", "source": source, "lines": lines}


def parse_plain(plain_text: str, source: str) -> dict | None:
    lines = []
    for raw in (plain_text or "").splitlines():
        text = clean_line(raw)
        if text:
            lines.append({"at": 0, "text": text, "rom": ""})
            if len(lines) >= MAX_LINES:
                break
    if not lines:
        return None
    return {"status": "plain", "source": source, "lines": lines}


def fetch_better_lyrics(title: str, artist: str, album: str, duration: int) -> dict | None:
    params = {"s": title, "a": artist}
    if duration > 0:
        params["d"] = str(duration)
    if album:
        params["al"] = album
    raw = http_get("https://lyrics-api.boidu.dev/getLyrics?" + urllib.parse.urlencode(params))
    if not raw:
        return None
    try:
        obj = json.loads(raw)
    except ValueError:
        return None
    ttml = obj.get("ttml")
    if isinstance(ttml, str) and ttml:
        return parse_ttml(ttml, "BetterLyrics")
    return None


def youtube_post(endpoint: str, client: tuple[str, str], body: dict) -> dict:
    body = {**body, "context": {"client": {"clientName": client[0], "clientVersion": client[1], "hl": "en"}}}
    req = urllib.request.Request(
        f"https://music.youtube.com/youtubei/v1/{endpoint}?prettyPrint=false", json.dumps(body).encode(),
        {"Content-Type": "application/json", "User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as resp:
        return json.loads(resp.read(3 * 1024 * 1024))


def found(tree, key: str):
    if isinstance(tree, dict):
        for k, v in tree.items():
            if k == key:
                yield v
            yield from found(v, key)
    elif isinstance(tree, list):
        for v in tree:
            yield from found(v, key)


def fetch_youtube(video: str) -> dict | None:
    """Lyrics of the very recording that plays, so their times fit exactly."""
    if not re.fullmatch(r"[\w-]{11}", video):
        return None
    try:
        page = youtube_post("next", ("WEB_REMIX", "1.20261201.01.00"), {"videoId": video})
        ref = next((b for b in found(page, "browseId") if isinstance(b, str) and b.startswith("MPLYt")), None)
        if not ref:
            return None
        rows = next(found(youtube_post("browse", ("ANDROID_MUSIC", "7.21.50"), {"browseId": ref}), "timedLyricsData"), None)
        lines, synced = [], True
        for row in (rows or [])[:MAX_LINES]:
            words = clean_line(str(row.get("lyricLine") or ""))
            cue = row.get("cueRange") or {}
            if not words or words == "\u266a":
                continue
            synced = synced and "startTimeMilliseconds" in cue
            lines.append({"at": int(cue.get("startTimeMilliseconds") or 0), "end": int(cue.get("endTimeMilliseconds") or 0), "text": words, "rom": ""})
    except (OSError, ValueError, AttributeError, TypeError):
        return None
    return {"status": "synced" if synced else "plain", "source": "YouTube Music", "lines": lines} if lines else None


def match_score(hit_title: str, hit_artist: str, hit_dur: float | None, title: str, artist: str, duration: int) -> float | None:
    bt_q = base_title(title)
    bt_h = base_title(hit_title)
    if not bt_q or not bt_h:
        return None
    if bt_q != bt_h:
        # Allow minor suffix containment only when substantial
        if not (len(bt_q) >= 4 and (bt_q in bt_h or bt_h in bt_q)):
            return None
    if version_tags(title) != version_tags(hit_title):
        return None
    aq = artist_tokens(artist)
    ah = artist_tokens(hit_artist)
    if aq and ah:
        overlap = any(a in b or b in a for a in aq for b in ah)
        if not overlap:
            return None
    dur_pen = 0.0
    if duration > 0 and hit_dur is not None and hit_dur > 0:
        diff = abs(float(hit_dur) - float(duration))
        if diff > 18.0:
            return None
        dur_pen = diff
    exact_bonus = 0.0 if bt_q == bt_h else 4.0
    return dur_pen + exact_bonus


def fetch_lrclib(title: str, artist: str, album: str, duration: int) -> dict | None:
    # 1. Exact lookup first
    params = {"track_name": title, "artist_name": artist}
    if album:
        params["album_name"] = album
    if duration > 0:
        params["duration"] = str(duration)
    raw = http_get("https://lrclib.net/api/get?" + urllib.parse.urlencode(params))
    if raw:
        try:
            obj = json.loads(raw)
            if obj.get("instrumental"):
                return {"status": "none", "source": "LRCLIB", "lines": []}
            if obj.get("syncedLyrics"):
                res = parse_lrc(obj["syncedLyrics"], "LRCLIB")
                if res:
                    return res
            if obj.get("plainLyrics"):
                res = parse_plain(obj["plainLyrics"], "LRCLIB")
                if res:
                    return res
        except ValueError:
            pass

    # 2. Search fallback (handles reversed multi-artist names or YT video length delta)
    first_artist = re.split(r"[,&/]", artist)[0].strip() if artist else ""
    q = f"{title} {first_artist}".strip()
    raw = http_get("https://lrclib.net/api/search?" + urllib.parse.urlencode({"q": q}))
    if not raw:
        return None
    try:
        hits = json.loads(raw)
    except ValueError:
        return None
    if not isinstance(hits, list):
        return None

    best_synced = None
    best_plain = None
    for h in hits[:20]:
        if not isinstance(h, dict):
            continue
        score = match_score(
            str(h.get("trackName") or h.get("name") or ""),
            str(h.get("artistName") or ""),
            h.get("duration"),
            title,
            artist,
            duration,
        )
        if score is None:
            continue
        if h.get("syncedLyrics"):
            if best_synced is None or score < best_synced[0]:
                best_synced = (score, h["syncedLyrics"])
        elif h.get("plainLyrics"):
            if best_plain is None or score < best_plain[0]:
                best_plain = (score, h["plainLyrics"])

    if best_synced:
        res = parse_lrc(best_synced[1], "LRCLIB")
        if res:
            return res
    if best_plain:
        res = parse_plain(best_plain[1], "LRCLIB")
        if res:
            return res
    return None


def fetch_lrc_red(title: str, artist: str, duration: int) -> dict | None:
    q = norm(f"{base_title(title)} {artist}")
    raw = http_get("https://lrc.red/search.json?" + urllib.parse.urlencode({"q": q}))
    if not raw:
        return None
    try:
        hits = json.loads(raw).get("hits") or []
    except ValueError:
        return None

    best = None
    for h in hits[:15]:
        if not isinstance(h, dict) or not h.get("isrc"):
            continue
        isrc = str(h["isrc"]).strip()
        if not re.fullmatch(r"[A-Za-z0-9_-]{8,24}", isrc):
            continue
        score = match_score(
            str(h.get("title") or ""),
            str(h.get("artist") or ""),
            h.get("duration"),
            title,
            artist,
            duration,
        )
        if score is None:
            continue
        if best is None or score < best[0]:
            best = (score, isrc, str(h.get("cover") or ""))

    if not best:
        return None
    ttml_raw = http_get(f"https://lrc.red/s/{best[1]}.ttml")
    if not ttml_raw:
        return None
    res = parse_ttml(ttml_raw.decode("utf-8", "replace"), "lrc.red")
    if res and best[2].startswith("https://lrc.red/"):
        res["cover"] = best[2]
    return res


def cache_key(title: str, artist: str, duration: int) -> str:
    bucket = round(duration / 5) * 5 if duration > 0 else 0
    raw = f"{base_title(title)}|{','.join(sorted(artist_tokens(artist)))}|{bucket}"
    return hashlib.sha256(raw.encode("utf-8")).hexdigest()[:24]


def read_cache(key: str) -> dict | None:
    path = os.path.join(CACHE_DIR, f"{key}.json")
    try:
        st = os.stat(path)
        with open(path, "r", encoding="utf-8") as f:
            obj = json.load(f)
        ttl = CACHE_TTL_NONE if obj.get("status") == "none" else CACHE_TTL_FOUND
        if time.time() - st.st_mtime <= ttl:
            return obj
    except (OSError, ValueError):
        pass
    return None


def write_cache(key: str, data: dict) -> None:
    try:
        os.makedirs(CACHE_DIR, exist_ok=True)
        tmp = os.path.join(CACHE_DIR, f".{key}.{os.getpid()}.tmp")
        dst = os.path.join(CACHE_DIR, f"{key}.json")
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)
        os.replace(tmp, dst)
        # Prune oldest files if over limit
        entries = [
            (os.path.getmtime(os.path.join(CACHE_DIR, name)), os.path.join(CACHE_DIR, name))
            for name in os.listdir(CACHE_DIR)
            if name.endswith(".json")
        ]
        if len(entries) > CACHE_MAX_FILES:
            entries.sort()
            for _, p in entries[: len(entries) - CACHE_MAX_FILES]:
                try:
                    os.remove(p)
                except OSError:
                    pass
    except OSError:
        pass


def main() -> None:
    title = sys.argv[1] if len(sys.argv) > 1 else ""
    artist = sys.argv[2] if len(sys.argv) > 2 else ""
    album = sys.argv[3] if len(sys.argv) > 3 else ""
    try:
        duration = int(float(sys.argv[4])) if len(sys.argv) > 4 and sys.argv[4] else 0
    except ValueError:
        duration = 0
    video = sys.argv[5] if len(sys.argv) > 5 else ""

    if not title.strip():
        print(json.dumps({"status": "none", "source": "", "lines": []}))
        return

    key = cache_key(title, artist, duration)
    cached = read_cache(key)
    # Words without times, found before YouTube was asked, are looked up again.
    if cached is not None and "asked" in cached and (cached.get("status") == "synced" or cached["asked"] == video):
        print(json.dumps(cached, ensure_ascii=False))
        return

    # Query all sources in parallel so lyrics appear in ~300-600ms instead of
    # waiting sequentially for timeouts/404s. Prefer BetterLyrics/lrc.red (TTML
    # with romanisation + square cover), but never stall if LRCLIB already has
    # synced lyrics ready.
    fetchers = {
        "better": lambda: fetch_better_lyrics(title, artist, album, duration),
        "lrc_red": lambda: fetch_lrc_red(title, artist, duration),
        "lrclib": lambda: fetch_lrclib(title, artist, album, duration),
        "youtube": lambda: fetch_youtube(video),
    }
    results: dict[str, dict | None] = {}
    pool = concurrent.futures.ThreadPoolExecutor(max_workers=4)
    futures = {pool.submit(fn): name for name, fn in fetchers.items()}
    pending = set(futures.keys())
    lrclib_synced_at: float | None = None

    while pending:
        timeout = 0.35 if lrclib_synced_at is not None else 5.0
        done, pending = concurrent.futures.wait(
            pending, timeout=timeout, return_when=concurrent.futures.FIRST_COMPLETED
        )
        if not done:
            break
        for fut in done:
            name = futures[fut]
            try:
                res = fut.result()
            except Exception:
                res = None
            results[name] = res
            if res and res.get("status") == "synced":
                if name in ("better", "lrc_red"):
                    # Best-tier synced source arrived — use immediately!
                    pool.shutdown(wait=False, cancel_futures=True)
                    write_cache(key, res)
                    print(json.dumps(res, ensure_ascii=False))
                    return
                if name in ("lrclib", "youtube") and lrclib_synced_at is None:
                    lrclib_synced_at = time.monotonic()
        if lrclib_synced_at is not None and (time.monotonic() - lrclib_synced_at) >= 0.35:
            break

    chosen = None
    for name in ("better", "lrc_red", "youtube", "lrclib"):
        res = results.get(name)
        if res and res.get("status") == "synced":
            chosen = res
            break
    if chosen is None:
        for name in ("better", "lrc_red", "youtube", "lrclib"):
            res = results.get(name)
            if res and res.get("status") == "plain":
                chosen = res
                break

    if chosen and chosen["source"] == "YouTube Music" and not all(line["text"].isascii() for line in chosen["lines"]):
        # Show them at once, then add the same lines in Latin letters if
        # another source wrote them so.
        print(json.dumps(chosen, ensure_ascii=False), flush=True)
        for fut in concurrent.futures.wait(pending, timeout=5.0).done:
            try:
                results[futures[fut]] = fut.result()
            except Exception:
                pass
        for other in results.values():
            if other and other is not chosen and len(other["lines"]) == len(chosen["lines"]):
                for line, same in zip(chosen["lines"], other["lines"]):
                    if not line["text"].isascii() and same["text"].isascii():
                        line["rom"] = same["text"]
    pool.shutdown(wait=False, cancel_futures=True)
    result = chosen or {"status": "none", "source": "", "lines": []}
    result["asked"] = video
    write_cache(key, result)
    print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()

<div align="center">

# Wall

**One living picture across two monitors, on two computers.**

An [Omarchy](https://omarchy.org) desktop wall that hears your music, sings the lyrics<br>
and shows what your machines are up to. Written in [Blood](https://github.com/anomalyco/blood).

<img src="docs/lake.webp" width="100%" alt="A waterfall on the tall monitor runs into a lake that goes on across the wide one, under an aurora">

</div>

The tall monitor hangs on one computer, the wide one on another. No picture is sent between them:
each draws its own half from the same clock and the same sounds, so a wave that leaves one
screen arrives on the other.

- **Plays along.** Eight bands of sound, drums, claps and notes drive the effects, each timed to when the speaker is heard.
- **Sings along.** Lyrics light up word by word, in time, where a source has the timing.
- **Changes together.** Songs, covers and looks switch at an agreed moment on both screens, typically within 10 ms.
- **Takes the color of the cover.** The aurora, the lake and the line between the screens turn to match the album.
- **Keeps an eye on things.** Clock, weather, temperatures, fans, memory and disks of both computers, and what your [T3 Code](https://t3.codes) agents are doing.
- **Knows what your plans have left.** What remains of Claude, Codex, Antigravity and every other subscription T3 Code reads, and when it refills. Tools without a paid plan stay away; a new one turns up by itself.
- **Follows the work.** A build or a render on either computer fills the line that runs across both screens, and ends in a wave over both.
- **Steps aside.** It lives on the empty desktop. Open a window on one screen and the other carries on by itself.

## Eight looks

| | |
|:---:|:---:|
| <img src="docs/mercury.webp" alt="Mercury"><br>**mercury** · a mountain lake at night, with leaping fish | <img src="docs/eyes.webp" alt="Eyes"><br>**eyes** · they watch the bugs, and you |
| <img src="docs/ribbons.webp" alt="Ribbons"><br>**ribbons** · silk that turns the corner, one band of sound each | <img src="docs/clockwork.webp" alt="Clockwork"><br>**clockwork** · a pendulum drives an orrery next door |
| <img src="docs/prism.webp" alt="Prism"><br>**prism** · white light in, a spectrum out | <img src="docs/tectonic.webp" alt="Tectonic"><br>**tectonic** · a fault line and its tremors |
| <img src="docs/synapse.webp" alt="Synapse"><br>**synapse** · one nerve, firing across the gap | <img src="docs/calm.webp" alt="Calm"><br>**calm** · Michelangelo, with the spark drawn in |

## While you play

The other computer has gone into Windows for a game? Then this wall is on its own, and turns into one. The edge towards the other
screen tears open into a portal, the old wall falls apart into pixels, and a tiny hero jumps out to keep it safe: he fights the
bugs that leak through, rests by a fire on top of the clock, and gains a level every ten minutes you play. The time, your agents, the
readings, your notes and the words of a song are all still there. When you are back he goes home, and the picture sharpens again.

<p align="center"><img src="docs/arcade.webp" alt="Arcade" width="420"></p>

**arcade** is the first of the gaming looks, which are made for one tall monitor; `wall game arcade` picks one. The wall reads
`{"state": "home|waiting|leaving|gaming|coming", "since": 0, "began": 0, "pc": "on|off"}` from `gameFile`
(`~/.local/state/duo/game.json`), so any script that knows when you play can switch it.

## Install

You need [Hyprland](https://hypr.land), as [Omarchy](https://omarchy.org) sets it up, a graphics driver with OpenGL ES 3, and
[Blood](https://github.com/anomalyco/blood) to build it. One monitor is enough; two make the picture whole.

```bash
git clone https://github.com/acephos/wall && cd wall
./install.sh          # builds both programs, puts them in ~/.local/share/wall and starts the wall
./install.sh HOST     # the same for another computer you reach over ssh
```

It runs as the user service `wall` and adds one line to `~/.config/hypr/hyprland.lua`, for what it asks of Hyprland (`desktop.lua`).
It draws with Pango and Cairo, hears music through PipeWire, finds players over MPRIS and asks for lyrics with `curl`, all of which
Omarchy has. To be rid of it: `systemctl --user disable --now wall`.

### Two computers

Put them on the same private network ([Tailscale](https://tailscale.com) is what we use) and give each its part in
`~/.config/omarchy/wall.json`. The one with the music and the tall monitor:

```json
{"role": "main", "name": "left", "peerName": "right", "listen": "100.64.0.1", "peer": "100.64.0.2", "port": 7667, "look": "mercury"}
```

The one on its right:

```json
{"role": "side", "name": "right", "peerName": "left", "peer": "100.64.0.1", "port": 7667, "drop": 299}
```

The link is not encrypted by itself and accepts only the address in `peer`. Keep it on a private network.

| Setting | What it does |
|---|---|
| `look` | the look of both walls; set it on the main one |
| `drop` | how far the top of the side screen sits below the top of the main one, 3.6 to the millimetre |
| `monitor` | which output shows the wall, such as `HDMI-A-1`; by default the first external one |
| `sync` | moves effects and lyrics later (ms), or earlier below 0, if your speaker is late |
| `fps`, `fast` | how often effects move at rest, and while something crosses the screens |
| `picture` | an image of your own for the side wall in `calm`, when the other wall is away |
| `game`, `gameFile` | the look while you play, and where the wall reads whether you do |
| `chip` | the graphics chip that draws, if there are several; `/dev/dri/renderD128` unless you say so |
| `probe` | `true` logs what each wall shows and when, to check that they agree |

Changes to the file count at once. From a terminal: `wall look ribbons`, `wall sync 40`, `wall say "Back at six"`, `wall clear`.
[apportd](https://github.com/acephos/apportd) switches looks from an Android phone.

## What it costs

Memory, processor and size measured on 26 December 2026, freshly started, with the eyes at rest on both screens; the rest on
24 December with a song and its words.

| | Mac mini from 2014, 1080 × 1920 | Laptop with a Ryzen 5 5600H, 2560 × 1440 |
|:---|---:|---:|
| Memory, all of it | 53 MB | 42 MB |
| Processor, of one core | 1.9 % | 0.9 % |
| Memory behind an open window | 9 MB | |
| Processor behind an open window | 0.01 % | |

| In detail | |
|:---|:---|
| **Size** | `paint` 505 KB, `wall` 496 KB. Nothing else to install |
| **One picture of the lake** | 7.0 ms on the Mac's Intel Iris 5100, which we hold at 700 MHz to keep it cool |
| **One picture of the others** | calm 1.7 · synapse 1.8 · prism 1.9 · tectonic 2.0 · ribbons 2.3 · clockwork 2.5 · eyes 3.7 ms |
| **In step** | 38 of 38 changes of song, cover and look came within 22 ms on both screens, most within 7 |

## Made with Blood

The whole wall is written in **[Blood](https://github.com/anomalyco/blood)**, [Anomaly](https://github.com/anomalyco)'s systems language: 12,300 lines
without any unsafe code, and the drawings in GLSL. The numbers above are its doing. It became two programs:

- `paint` is the wall. It speaks Wayland itself and draws every look straight on the graphics chip.
- `wall` is its helper: it hears the music, finds the lyrics, reads the computer and keeps the two walls in touch. It needs nothing but libc.

The lake was modelled in Blender and is lit live. [How it works](docs/how-it-works.md) goes through all of it.

## Credits

- [Blood](https://github.com/anomalyco/blood) and the people at Anomaly who make it
- *The Creation of Adam*, Michelangelo, public domain, by way of Wikimedia Commons
- [Instrument Sans](https://github.com/Instrument/instrument-sans), [SIL Open Font License](fonts/OFL-InstrumentSans.txt), cut into four weights
- [Instrument Serif](https://github.com/Instrument/instrument-serif), [SIL Open Font License](fonts/OFL.txt)
- [Jersey 10](https://github.com/scfried/soft-type-jersey), [SIL Open Font License](fonts/OFL-Jersey10.txt)
- Lyrics from [LRCLIB](https://lrclib.net), BetterLyrics, lrc.red and YouTube Music. They are fetched for the song that plays and belong to their owners

## Its neighbours

[apportd](https://github.com/acephos/apportd) switches the looks from a phone. [Doomscroller](https://github.com/acephos/doomscroller) is what covers the tall wall in the evening.

## License

[MIT](LICENSE). The fonts keep their own licenses, linked above.

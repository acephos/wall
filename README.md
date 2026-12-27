<div align="center">

# Wall

**One living picture across two monitors, on two computers.**

<img src="docs/lake.webp" width="100%" alt="A waterfall on the tall monitor runs into a lake that goes on across the wide one, under an aurora, while the words of a song light up in the sky">

It hears your music, sings the lyrics and shows what your machines are up to.<br>
An [Omarchy](https://omarchy.org) desktop wall, written in [Blood](https://github.com/anomalyco/blood).

[The looks](#eight-looks) · [How two become one](#how-two-become-one) · [Install](#install) · [What it costs](#what-it-costs) · [How it works](docs/how-it-works.md)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/wall-stats-dark.svg">
  <img src="docs/wall-stats-light.svg" width="760" alt="53 MB of memory, 1.9 % of one core, 980 KB for both programs, no unsafe lines">
</picture>

</div>

## What it does

<table>
<tr><td><b>Plays along</b></td><td>Eight bands of sound, drums, claps and notes drive the effects, each timed to when the speaker is heard.</td></tr>
<tr><td><b>Sings along</b></td><td>Lyrics light up word by word, in time, where a source has the timing.</td></tr>
<tr><td><b>Wears the cover</b></td><td>The aurora, the lake and the line between the screens take the colors of the album.</td></tr>
<tr><td><b>Changes together</b></td><td>Songs, covers and looks switch at an agreed moment on both screens.</td></tr>
<tr><td><b>Keeps an eye on things</b></td><td>Clock, weather, temperatures, fans, memory and disks of both computers, and what your <a href="https://t3.codes">T3 Code</a> agents are doing.</td></tr>
<tr><td><b>Knows your plans</b></td><td>What is left of Claude, Codex, Antigravity and every other subscription T3 Code reads, and when it refills.</td></tr>
<tr><td><b>Follows the work</b></td><td>A build or a render on either computer fills the line across both screens, and ends in a wave over both.</td></tr>
<tr><td><b>Steps aside</b></td><td>It lives on the empty desktop. Open a window on one screen and the other carries on by itself.</td></tr>
</table>

## Eight looks

The one at the top is **mercury**, a mountain lake at night. Here it is again with another cover, and the seven others:

<table>
<tr>
<td width="50%" align="center"><img src="docs/mercury.webp" alt="Mercury, in purple"><br><b>mercury</b><br>the fish leap on the drums</td>
<td width="50%" align="center"><img src="docs/eyes.webp" alt="Eyes"><br><b>eyes</b><br>they watch the bugs, and you</td>
</tr>
<tr>
<td align="center"><img src="docs/ribbons.webp" alt="Ribbons"><br><b>ribbons</b><br>silk that turns the corner, one band of sound each</td>
<td align="center"><img src="docs/clockwork.webp" alt="Clockwork"><br><b>clockwork</b><br>a pendulum drives an orrery next door</td>
</tr>
<tr>
<td align="center"><img src="docs/prism.webp" alt="Prism"><br><b>prism</b><br>white light in, a spectrum out</td>
<td align="center"><img src="docs/tectonic.webp" alt="Tectonic"><br><b>tectonic</b><br>a fault line and its tremors</td>
</tr>
<tr>
<td align="center"><img src="docs/synapse.webp" alt="Synapse"><br><b>synapse</b><br>one nerve, firing across the gap</td>
<td align="center"><img src="docs/calm.webp" alt="Calm"><br><b>calm</b><br>Michelangelo, with the spark drawn in</td>
</tr>
</table>

`wall look ribbons` switches both screens at once. So does a tap in [apportd](https://github.com/acephos/apportd), on an Android phone.

## How two become one

The tall monitor hangs on one computer, the wide one on another. No picture is ever sent between them: each draws its own half from
the same clock and the same sounds, so a wave that leaves one screen arrives on the other.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/wall-together-dark.svg">
  <img src="docs/wall-together-light.svg" width="760" alt="The song goes to the ear, which hears eight bands and the drums every 20 ms. From one clock, a wall on each computer draws its half: one on the tall monitor, one on the wide one">
</picture>
</div>

We timed 38 changes of song, cover and look. All came within 22 ms on both screens, most within 7, less than one picture of a 120 Hz monitor takes.

## While you play

<img src="docs/arcade.webp" align="right" width="290" alt="The gaming wall: a pixel world with a portal, a hero and bugs, and all the readings below">

The other computer has gone into Windows for a game? Then this wall is on its own, and turns into one.

The edge towards the other screen tears open into a portal, the old wall falls apart into pixels, and a tiny hero jumps out to keep it safe.
He fights the bugs that leak through, rests by a fire on top of the clock, and gains a level every ten minutes you play.

The time, your agents, the readings, your notes and the words of a song are all still there. When you are back he goes home, and
the picture sharpens again.

**arcade** is the first of the gaming looks, which are made for one tall monitor. `wall game arcade` picks one.

<details>
<summary>Tell it when you play</summary>
<br>

The wall reads a small file, `gameFile` in its settings (`~/.local/state/duo/game.json`), so any script that knows when you play
can switch it. The times are in unix seconds:

```json
{"state": "home|waiting|leaving|gaming|coming", "since": 0, "began": 0, "pc": "on|off"}
```

</details>

<br clear="right">

## Install

You need [Hyprland](https://hypr.land), as [Omarchy](https://omarchy.org) sets it up, a graphics driver with OpenGL ES 3, and
[Blood](https://github.com/anomalyco/blood) to build it. One monitor is enough; two make the picture whole.

```bash
git clone https://github.com/acephos/wall && cd wall
./install.sh          # builds both programs and starts the wall
./install.sh HOST     # the same for another computer, over ssh
```

It lives in `~/.local/share/wall`, runs as the user service `wall` and adds one line to `~/.config/hypr/hyprland.lua`, for what it asks of Hyprland (`desktop.lua`).
It draws with Pango and Cairo, hears music through PipeWire, finds players over MPRIS and asks for lyrics with `curl`, all of which
Omarchy has. To be rid of it: `systemctl --user disable --now wall`.

### Two computers

Put them on the same private network ([Tailscale](https://tailscale.com) is what we use) and give each its part in
`~/.config/omarchy/wall.json`. The one with the music and the tall monitor:

```json
{
  "role": "main", "name": "left", "peerName": "right", "look": "mercury",
  "listen": "100.64.0.1", "peer": "100.64.0.2", "port": 7667
}
```

The one on its right:

```json
{
  "role": "side", "name": "right", "peerName": "left", "drop": 299,
  "peer": "100.64.0.1", "port": 7667
}
```

> [!IMPORTANT]
> The link is not encrypted by itself and accepts only the address in `peer`. Keep it on a private network.

<details>
<summary><b>All settings</b></summary>
<br>

| Setting | What it does |
|:---|:---|
| `look` | the look of both walls; set it on the main one |
| `drop` | how far the top of the side screen sits below the top of the main one, 3.6 to the millimetre |
| `monitor` | which output shows the wall, such as `HDMI-A-1`; by default the first external one |
| `sync` | moves effects and lyrics later (ms), or earlier below 0, if your speaker is late |
| `fps`, `fast` | how often effects move at rest, and while something crosses the screens |
| `picture` | an image of your own for the side wall in `calm`, when the other wall is away |
| `game`, `gameFile` | the look while you play, and where the wall reads whether you do |
| `chip` | the graphics chip that draws, if there are several; `/dev/dri/renderD128` unless you say so |
| `probe` | `true` logs what each wall shows and when, to check that they agree |

</details>

Changes to the file count at once. From a terminal: `wall look ribbons`, `wall sync 40`, `wall say "Back at six"`, `wall clear`.

## What it costs

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/wall-looks-dark.svg">
  <img src="docs/wall-looks-light.svg" width="760" alt="Milliseconds for one picture: calm 1.7, synapse 1.8, prism 1.9, tectonic 2.0, ribbons 2.3, clockwork 2.5, eyes 3.7, mercury 7.0. A 120 Hz monitor gives 8.3">
</picture>
</div>

| | Mac mini from 2014<br>1080 × 1920 | Laptop, Ryzen 5 5600H<br>2560 × 1440 |
|:---|---:|---:|
| Memory, all of it | 53 MB | 42 MB |
| Processor, of one core | 1.9 % | 0.9 % |
| Behind an open window | 9 MB, 0.01 % | |
| `paint`, the wall | 496 KB | 496 KB |
| `wall`, its helper | 484 KB | 484 KB |

<sub>Memory and processor measured on 26 December 2026, freshly started, with the eyes at rest on both screens; the pictures and how well the
two agree on 24 December, with a song and its words. The Mac's Intel Iris 5100 is held at 700 MHz to keep it cool.</sub>

## Made with Blood

The whole wall is written in **[Blood](https://github.com/anomalyco/blood)**, [Anomaly](https://github.com/anomalyco)'s systems language: 12,300 lines
without any unsafe code, and the drawings in GLSL. The numbers above are its doing. It became two programs:

- `paint` is the wall. It speaks Wayland itself and draws every look straight on the graphics chip.
- `wall` is its helper: it hears the music, finds the lyrics, reads the computer and keeps the two walls in touch. It needs nothing but libc.

The lake was modelled in Blender and is lit live. [How it works](docs/how-it-works.md) goes through all of it.

## Its neighbours

- [apportd](https://github.com/acephos/apportd) switches the looks from a phone, next to music, video and the rest of the desk.
- [Doomscroller](https://github.com/acephos/doomscroller) is what covers the tall wall in the evening.

## Credits

- [Blood](https://github.com/anomalyco/blood) and the people at Anomaly who make it
- *The Creation of Adam*, Michelangelo, public domain, by way of Wikimedia Commons
- [Instrument Sans](https://github.com/Instrument/instrument-sans), [SIL Open Font License](fonts/OFL-InstrumentSans.txt), cut into four weights
- [Instrument Serif](https://github.com/Instrument/instrument-serif), [SIL Open Font License](fonts/OFL.txt)
- [Jersey 10](https://github.com/scfried/soft-type-jersey), [SIL Open Font License](fonts/OFL-Jersey10.txt)
- Lyrics from [LRCLIB](https://lrclib.net), BetterLyrics, lrc.red and YouTube Music. They are fetched for the song that plays and belong to their owners
- In the pictures: covers from Unsplash, by way of [Lorem Picsum](https://picsum.photos), for a song that doesn't exist

[MIT](LICENSE). The fonts keep their own licenses, linked above.

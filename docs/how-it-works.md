<div align="center">

# How the wall works

[A picture](#a-picture) · [What it knows](#what-it-knows) · [Together](#together) · [The looks](#the-looks) · [The lake](#mercury) · [Type](#type) · [The gaming look](#the-gaming-look)

</div>

Notes for whoever changes the wall. Two machines run it: **omace**, a 2014 Mac mini with
Intel graphics and a tall monitor (the *main* wall), and **acephos**, a laptop with an
RTX card and a wide monitor to its right (the *side* wall). omace is the slow one, and much
here is the way it is so that omace keeps up.

Everything is in `blood/`, one folder of [Blood](https://github.com/anomalyco/blood) without any unsafe code, and `blood/build.sh`
makes two programs of it: `bin/paint`, the wall itself, and `bin/wall`, its helper. The drawings are GLSL, in `blood/drawings/`, and
go into the program as text. Both computers draw from the same clock (`world.blood`, `world.glsl`), each for itself.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="wall-together-dark.svg">
  <img src="wall-together-light.svg" width="760" alt="The song goes to the ear, then to a wall on each computer, and each draws its half">
</picture>
</div>

## A picture

`paint.blood` is one loop that sleeps until something is heard or the next picture is due. It speaks Wayland itself
(`wayland.blood`): one surface over the empty desktop, which it takes away the moment Hyprland tells of a window there (`crew.blood`). `fps` and `fast` set how often a picture is made, at rest and while something moves. It is made for the moment at which it
will be seen, which the monitor tells for each one, and handed straight to the desktop from memory of the chip's own (`glass.blood`).

A look is a list of drawings (`recipe` in `looks.blood`), each a net of points or a box with a few numbers in one block. What omace's
chip taught us, all of it measured:

- What is the same for a whole picture, row or column is worked out once: in the vertex part, or in a small picture of its own that
  the drawing then reads. The eyes keep a table of eyes, the line its wave, the lake its drums and leaping fish.
- What is soft is drawn small: the aurora and the light behind the first four looks for every second to fourth point.
- Only the points that something can reach are drawn. Of the ribbons' picture the rest stays as it was in the last one.
- Many short programs beat a long one, but small triangles cost more than they save.
- Time goes into a sine as `spin(k)`, `t * k` kept under one turn: Intel's chip loses the fine part of a large angle, and on omace
  the song's line came out in steps.
- The driver keeps a copy of every compiled piece of a program for as long as it may be needed, about 0.3 MB each, so the pieces are
  let go once a drawing is put together (`scene.blood`).
- The drawings' texts lie packed in the program (`drawings.sh`, `unpack.blood`), and only those the wall needs are unpacked. The
  numbers for the chip go into one room that is kept, and only when they have changed.

Words are set by Pango and drawn once by Cairo, side by side on one sheet in the chip's memory (`letters.blood`), so a picture takes
them from there for next to nothing. `page.blood` and `walls.blood` say what stands where, `sheet.blood` finds out which boxes have
changed. The words of a song are set one by one (`verse.blood`), so each can light up and lift when it is sung.

Hyprland goes on blurring behind the dock and the bar also when the wall hides both, which cost omace's chip more than the wall
itself. `desktop.lua` switches that off while the wall is up.

If the monitor or a setting that matters changes, the wall begins anew in its own place. Its helpers are started again within a
tenth of a second when they end, and ended when they hang. A break in the link shows only after two seconds, as most are mended by then.

<div align="center">
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="wall-looks-dark.svg">
  <img src="wall-looks-light.svg" width="760" alt="Milliseconds for one picture of each look, on omace">
</picture>
</div>

## What it knows

Everything the pictures can't do themselves is the helper, `bin/wall`. It speaks to the sound server, PipeWire, the message bus and
T3's database directly, by their own protocols and file format, so it needs no library but libc and starts in about 2 ms. The wall
starts it once for each thing it has to know (`crew.blood`), and every one of them says it line by line. A cover is a picture made by a
stranger, so the helper reads that too and hands the wall nothing but points. Its readers for PNG, JPEG and WebP are its own
(`picture.blood`, `jpeg.blood`, `webp.blood`): they work on eight points at once and give the points the usual libraries give, and a
damaged file is refused, never half shown. The pictures of a look are read by two processes at once.

The music is heard by `wall ear` on the main machine: every 20 ms the loudness of eight bands, and the moments a
drum, a note or a sharp sound begins, each stamped with when it sounded. The
speaker is later than that by `delay`, which PipeWire knows; both walls show a
sound at that moment by one clock, the main machine's, which the link finds to a
few ms. `wall ear` also finds where the song is: players tell it about once a
second, so what counts is the moment it changes. If a speaker is later than it
says, `wall sync MS` moves effects and lyrics together.

What the wall knows of the computer comes from `wall watch`: a JSON line whenever
something changes. It sleeps until the kernel tells it that T3's database, the job file, the note or the wallpaper
changed, so those show within milliseconds; only the sensors are asked, every 8 s. It reads the pages of the
database itself (`db.blood`), never writing, and only what is new: the log beside the database tells which pages T3 has written
since the last look, and of those only the columns that are shown are read (`chats.blood`).
`wall listen` and `wall call` keep the two walls in touch: one loop without threads that walks once over each
message and passes on only what a wall may say.

`blood/build.sh trial` also builds `bin/trial`, which treats the helper roughly from outside and tells how fast it is: `trial watch` on a
pretend home folder, `trial link` with rubbish, a frozen partner and an older helper on the other side.

> [!NOTE]
> An Intel chip's load takes privileges to read, so a small service of ours writes it to
> `/run/omace-gpu/busy` (0 to 100); without it that reading is left out. Another measures disk parts
> that are not open, such as Windows beside Linux, into `/run/disk-space.json`:
> `{"nvme0n1p3": {"name", "size", "used"}}` in bytes; without it a disk's use leaves them out.

What is left of the AI plans is read from where T3 Code's server keeps it, `~/.t3/caches/<tool>.json`, refreshed there about once a
minute; nothing is asked of any service. All tools look the same in it, so none is named in the code but for the order
(`plans.blood`). A plan shows its session and its week, and does so for each kind of models that has its own allowance. Signed-out tools and free plans are left out, and one not refreshed for half an hour fades.

Builds, tests and renders fill the line across both screens (`work.blood`, and `Show.labor` in `paint.blood`). Whatever runs them writes `$XDG_RUNTIME_DIR/duo/now.json`, times in ms:

```json
{ "jobs": [{ "name": "wall", "kind": "building", "pid": 4211, "began": 1797930000000, "expect": 90000 }],
  "ended": { "name": "wall", "began": 1797929900000, "at": 1797929990000, "ok": true } }
```

`kind` is building, testing, rendering or running, and `expect` is how long it usually takes, 0 when
unknown: then only a light runs along the line. The reader drops jobs whose `pid` is gone, and each
wall adds the other's jobs to its own. A job that ran for 10 s or more ends with a wave over both
screens, gold when it worked and rose when it failed; the name of a failed one stays for a minute.

Three more kinds come first, before any build, so the owner is never left wondering: `testing` with
`by`, the chat that runs the test, `playing`, a chat that makes sound, and `unknown`, in the alert colour,
for sound from a program nobody listed. With a song on and no side wall they stand where a note would.

## Together

Both walls change together. The link sends the main wall's state the moment it
changes (a pause reaches the other wall within a few ms), and the words of a song
go on their own, once for each song, ahead of the state that says they are there.
A switch of look is not shown at once: the main wall names a moment 200 ms ahead
(`set_look` with `at`, by the main machine's clock) and both walls turn then, to
within a frame. A new cover is fetched at 544 px once for every use of it; each
wall says when it has it (`ready`), and the main wall then names `artAt`, a moment
for both to cross over to it (it waits up to 1.5 s for the other wall, 6 s for its own). A pause keeps
the cover, its light and the words, so a song comes back at once; after 15 s of
silence they go. Fifteen seconds after the wall starts every look is made ready, one after the other and out of sight, so even the
first switch to one does not stop to load it. With `"probe": true` in `wall.json` each wall logs when it showed what, by the main
clock (`wallprobe` in the journal), and how many pictures it makes. The two then agree within 22 ms, mostly within 7.

## The looks

`"look"` in the main wall's `wall.json` picks the look for both at once, and `wall look NAME` sets it.

### calm

<p align="center"><img src="calm.webp" width="520" alt="calm"></p>

`calm` is a painting: the two hands are from Michelangelo's Creation of Adam (public domain, Wikimedia Commons), laid out around the
gap by `art/compose.py`. `world.frag` draws picture, light and the dark under the text in one go, `thread.*` and `spark.*` what passes
between the fingertips, `dust.*` only the specks.

### clockwork, prism, tectonic, synapse

`clockwork`, `prism`, `tectonic` and `synapse` are one drawing each, made in two or three steps (`stage.glsl`).

### eyes

<p align="center"><img src="eyes.webp" width="520" alt="eyes"></p>

`eyes` is a skin full of eyes and mouths (`eyes.*`), all watching the bugs of `bugs.*`. One bug flies for every chat at work, a chat
that waits turns every eye red and at you, and with each minute one great eye opens across both monitors. Its clock is in Instrument Serif.
They move by `kick`, `snap`, `loud` and `voice`; their lyrics are sung word
by word in the great mouth. `wall lyrics` takes the times from BetterLyrics,
lrc.red, YouTube Music (the very recording that plays) or LRCLIB.

### ribbons

<p align="center"><img src="ribbons.webp" width="520" alt="ribbons"></p>

`ribbons` is made for the two monitors as they stand, one tall and one wide:
eight silk ribbons fall down the tall one, turn a quarter circle around the
middle of the gap (`HUB` in `ribbon.vert`) and run out level over the
wide one. They are cloth (`silk.blood`): eight long strips that hang still, are pulled back to where they belong and carry every push
along as a wave, in steps of a 240th of a second. Whatever each wall began with dies away within seconds, so both show the same
without telling each other. `ribbon.vert` bends one strip for each the way the cloth lies, `ribbon.frag` makes it satin: for every
point it finds where the line of sight meets the hollow cloth and how its threads lie to the light.

A place on it is a lane and `u`, the way along the bundle, which both walls share. `music.blood` gives the cloth its blows, each at the
moment the sound reaches the room. A drum lands on the corner and runs out along both walls, hardest on the heavy ribbons, which also
lean out with the bass. A note plucks one of the three in the middle, at its pitch along the way; what is high makes the two light ones
flutter; a clap wrings all of them around one place. The light behind them is the cover's, far out of focus and dark (`haze.frag`,
`ground.frag`). Where the song is, the silk shines a little more, dimmer beyond, and the ribbons part for the line that is sung. When the other wall is covered or
away, the words of a song move below the turn on the tall one.

### mercury

<p align="center"><img src="mercury.webp" width="520" alt="mercury"></p>

`mercury` is a mountain lake at night, modelled, not photographed: one camera
looks over both monitors, the mountain stands on the tall one and the lake runs
on under the wide one. `model/` makes it, on the faster machine, in two hands:

- Blender with Python: `land.py` raises the land, wears it down with rain and lets
  the shores freeze, `scene.py` gives it rock and snow, lays the stones and notes
  where plants may stand (`ground.blend`). `water.py` lets 150000 drops run down it
  and notes how long each place is from the spring; it needs no new run unless the
  stream's bed changes (`water.npz`).
- Baku (a headless Blender for agents, scripts in JavaScript): `baku/plants.js`
  grows firs under snow, birches and grass, `baku/fish.js` models the char,
  `baku/build.js` plants all of it and hangs the ice (`valley.blend`), and
  `baku/render.js` renders it once for each light (moon, left sky, right sky), once
  for color and once for distance and sway, and all that again from under the water
  for the reflection. Baku writes no layered EXR, hence the extra pictures.

`bake.py` packs all that into `scene/`; `baku/fish_out.js` writes the fish. Render
at scale 1 with 64 samples, then turn the PNGs into lossless webp.

`Stage.lake` in `looks.blood` puts it together live, in parts (`view.frag` with a different word defined for each), as omace's chip
runs short programs twice as fast. The open lake is worked out for every other point along a row (`pool.frag`): nothing it shows is
narrower than that. It lights the land in the colors of the aurora, moves the stream by its
map, tips the lake with waves and rings, has it glow with the bass, stands shafts
of light in it that the drums throw toward the far shore, and bends the trees. The curtains of light are a picture of their own
(`rays.frag`, `aurora.frag`), read once for the sky and once for the lake. `spray.*` throws the drops. The words of a song are light in the sky there, so the lake mirrors
them. Everything comes from the shared clock and the same sounds, so both
screens agree without sending a picture.

Night is dark here: the moon barely lights the land, the aurora does a little, and the lake is the light.
The lake programs add it under the surface: threads of living light near the surface, a fainter layer
deeper down, both bent by the waves, sparks where the water is stirred, and the bed itself glowing in
patches in the cover's color. Music does not make waves: the bass lights the whole bed and makes the
threads blaze, and every drum sends a ring of light out from under the fall. The fall's push spreads
over the whole lake as chop and broken rings; foam stays at its foot, lather boiling up where it lands
and a few streaks torn away within some 60 m. Mist lies on the far water in two banks, a far one of
small slow puffs against the shore and a nearer one of larger, faster billows. A new cover loads
behind the shown one (`art.blood`) and both walls cross over to it at `artAt`, a
moment the main wall picks once both have it; a cover that is not square waits up to 0.9 s for the lyrics helper's, so it changes once. The land and lake maps are rendered with depth of field (focus 250 m, the plunge):
the near shore is soft, the fall sharp. The fall glows in threads that run down with the water; mist boils up
from its foot, hidden by what stands nearer (the land maps' distance, `tone` alpha).

The fish (`fish.*`) are true 3D arctic char, modelled in Baku (`baku/fish.js`, skin 1024 square):
`fish.vert` reads every second of the 33 by 71 points of each from `fish-shape.webp`. They live in
meters, 0.55 to 0.85 m long, so they are as small as the camera would see them. `place()` works out
where each is from the clock alone, so both walls agree: a school follows its leader's track over both
walls, now gliding, now beating hard, and the tail beats as fast as the fish swims; they lean into
turns. The school pays the music no mind, but some
drums throw a fish out of the water, and one leaps every few seconds anyway, anywhere across both walls
and 12 to 55 m out (`World.leap` in `world.blood`). Two can be up at once, so time is cut in 3 s
turns that each take only their first leap: none is ever cut short. A leap: 4.2 m/s up, back in under
a second, nose following the arc;
`leap.vert` throws the splash, the lake rings. While music plays a leaper is a creature of light,
larger, in a color of its own: it glows from within, shifting into a second color along
its body, a halo follows it through the air, its splash sparkles in its color and it lights the water.
A fish on the other wall is dropped at once, or omace would pay for it.

## Type

One family in two faces: Instrument Sans for all that is read, Instrument Serif for the time where the picture is a landscape, a
painting or old brass (`clock_type` in `walls.blood`; every other look gives the time one weight that goes with it).
Four sizes, in units of 3.6 to the millimetre: 52 for what is being done, 38 for readings, 36 for the day and for names, 25 for
labels. `Sheet.readings` in `page.blood` lays everything measured on one grid of three, the same on both walls. The fonts lie there as
one file for each weight.

## The gaming look

<img src="arcade.webp" align="right" width="200" alt="arcade">

`arcade.blood` is a little world of 180 x 320 points. `arcade.frag` draws all of it into a picture of that size, sprites from
`scene/arcade.png` included, so its cost hardly depends on what happens in it. `portal.frag` puts it on the screen, six pixels to a
point, with the glow taken from smaller copies of the same picture, and with the old wall as a second one for the seconds in which one
becomes the other. The hero and the bugs are a few lines of code, moved with the wall's own clock. Text is Jersey 10 at whole multiples
of its dots. The sprites are drawn as rows of letters in `art/arcade.blood`: `cd art && blood run arcade.main --release` makes the
picture anew.

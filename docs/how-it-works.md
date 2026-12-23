# How it works

Notes for whoever changes the wall. Two machines run it: **omace**, a 2014 Mac mini with
Intel graphics and a tall monitor (the *main* wall), and **acephos**, a laptop with an
RTX card and a wide monitor to its right (the *side* wall). omace is the slow one, and much
here is the way it is so that omace keeps up.

`fps` and `fast` set how often the effects move, at rest and while something
crosses the screens. The effects are shaders in `shaders/`, computed on both
machines from the same clock (`world.glsl`); run `shaders/build.sh` after
changing one. A layer or ShaderEffectSource around anything that moves doubles
the frames drawn, which omace's graphics chip cannot afford.

`Effect.qml` paints picture, light and shading in one opaque pass. It picks a
shader for the scene (`wall_joined`, `wall_alone`, `wall_song`; with `_w` while a
wave crosses; `wall_full` in between), all from `wall_vert.glsl` and
`wall_frag.glsl`. What is the same for every pixel of a frame belongs in the
vertex part. `Dust.qml` draws only the specks, `line.frag` the line between the
walls, `bar.frag` a song's progress and `art.frag` its cover.

To keep the processor cool: an Item that moves or grows has the renderer sort
and upload all text again for that frame, so moving things are shaders. Text
that stands still is drawn once into a picture (`Still` in `Wall.qml`), except
over a cover's light, where its fine edges would come out a shade off. Rows of
readings and chats are made again only when they differ (`rows`); updating a
Text in place also loses those fine edges.

An Intel chip's load takes privileges to read, so a small service of ours writes it to
`/run/omace-gpu/busy` (0 to 100); without it that reading is left out. Another measures disk parts
that are not open, such as Windows beside Linux, into `/run/disk-space.json`:
`{"nvme0n1p3": {"name", "size", "used"}}` in bytes; without it a disk's use leaves them out. The two hands
are from Michelangelo's Creation of Adam (public domain, Wikimedia Commons);
`art/compose.py` laid them out around the gap.

`"look"` in omace's `wall.json` picks the look for both machines at once: `calm`
(this painting), `eyes`, `ribbons`, `clockwork`, `prism`, `mercury` (the mountain
lake), `tectonic` or `synapse`; `wall look NAME` sets it. `eyes` is `Eyes.qml`: eyes
and mouths from `shaders/eyes.*`, all watching the bugs of `shaders/bugs.*`. One
bug flies for every chat at work, a chat that waits turns every eye red and at
you, and with each minute one great eye opens across both monitors. `Eerie.qml` is its clock, in Instrument Serif
(SIL Open Font License, `fonts/OFL.txt`; cut down to the digits).

Everything the pictures can't do themselves is one program, `bin/wall`, written in Blood without any unsafe code
(`blood/`, built by `blood/build.sh`). It speaks to the sound server, PipeWire, the message bus and T3's database
directly, by their own protocols and file format, so it needs no library but libc and starts in about 2 ms.

The music is heard by `wall ear` on the main machine: every 20 ms the loudness of eight bands, and the moments a
drum, a note or a sharp sound begins, each stamped with when it sounded. The
speaker is later than that by `delay`, which PipeWire knows; both walls show a
sound at that moment by one clock, the main machine's, which the link finds to a
few ms. `wall ear` also finds where the song is: players tell it about once a
second, so what counts is the moment it changes. If a speaker is later than it
says, `wall sync MS` in `wall.json` moves effects and lyrics together.

What the wall knows of the computer comes from `wall watch`: a JSON line whenever
something changes. It sleeps until the kernel tells it that T3's database, the job file, the note or the wallpaper
changed, so those show within milliseconds; only the sensors are asked, every 8 s. It reads the pages of the
database itself (`blood/db.blood`), never writing. `blood/try.py` tries it on a pretend home folder.
`wall listen` and `wall call` keep the two walls in touch: one loop without threads that walks once over each
message and passes on only what a wall may say. `blood/try_link.py` tries them, also with rubbish and a frozen partner.

What is left of the AI plans is read from where T3 Code's server keeps it, `~/.t3/caches/<tool>.json`, refreshed there about once a
minute; nothing is asked of any service. All tools look the same in it, so none is named in the code but for the order
(`blood/plans.blood`). A plan shows its session and its week, and does so for each kind of models that has its own allowance. Signed-out tools and free plans are left out, and one not refreshed for half an hour fades.

Builds, tests and renders fill the line across both screens (`JobLine.qml`, words in
`JobText.qml`). Whatever runs them writes `$XDG_RUNTIME_DIR/duo/now.json`, times in ms:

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

Both walls change together. The link sends the main wall's state the moment it
changes (a pause reaches the other wall in about 15 ms), and the words of a song
go on their own, once for each song, ahead of the state that says they are there.
A switch of look is not shown at once: the main wall names a moment 200 ms ahead
(`set_look` with `at`, by the main machine's clock) and both walls turn then, to
within a frame. A new cover is fetched at 544 px once for every use of it; each
wall says when it has it (`ready`), and the main wall then names `artAt`, a moment
for both to cross over to it (it waits up to 1.5 s for the other wall, 6 s for its own). A pause keeps
the cover, its light and the words, so a song comes back at once; after 15 s of
silence they go. Soon after the wall starts every look is drawn once, too faint to
see (`warming` in `Stage.qml`, `Tower.qml`), so even the first switch to one does
not stop to load it. `"probe": true` in `wall.json` logs when each wall did and
showed what, by the main clock (`wallprobe` in the journal).

The eyes move by `kick`, `snap`, `loud` and `voice`; their lyrics are sung word
by word in the great mouth. `wall lyrics` takes the times from BetterLyrics,
lrc.red, YouTube Music (the very recording that plays) or LRCLIB.

`ribbons` is made for the two monitors as they stand, one tall and one wide:
eight silk ribbons fall down the tall one, turn a quarter circle around the
middle of the gap (`HUB` in `shaders/ribbons.glsl`) and run out level over the
wide one. `Ribbons.qml` is one mesh, shaped in the vertex shader, so it costs a
fraction of the other looks. A place on it is a lane and `u`, the way along the
bundle, which both walls share. During a song each ribbon is a band of the
sound: the bass swells the three heavy ones, the notes in the middle pluck the
next three like strings and light them at their pitch, the treble shivers in the
last two and throws glints, and a clap folds all of them over at one place.
All of it moves at once everywhere; sound that travelled along them looked late.
`Backdrop.qml` is the cover's light behind them, kept dark. The bright edge is
the song's place, and the ribbons part for the line that is sung. `Tower.qml`
is the tall wall's column beside them. When the other wall is covered or away,
the words of a song move below the turn on the tall one.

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

`Scene.qml` puts it together live, in parts (`land`, `fall`, `mouth`, `shore` and
`lake.frag`, all from `view.glsl`), as omace's chip runs short programs twice as
fast. It lights the land in the colors of the aurora, moves the stream by its
map, tips the lake with waves and rings, has it glow with the bass, stands shafts
of light in it that the drums throw toward the far shore, and bends the trees. What changes only from strip to strip, the curtains of light
(`aurora.glsl`) and the great swells, is worked out in `scene.vert`. `spray.*`
throws the drops. The words of a song are light in the sky there, so the lake mirrors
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
behind the shown one (`Atmosphere.qml`, `RoundedArt`) and both walls cross over to it at `artAt`, a
moment the main wall picks once both have it; a cover that is not square waits up to 0.9 s for the lyrics helper's, so it changes once. The land and lake maps are rendered with depth of field (focus 250 m, the plunge):
the near shore is soft, the fall sharp. The fall glows in threads that run down with the water; mist boils up
from its foot, hidden by what stands nearer (the land maps' distance, `tone` alpha).

The fish (`fish.*`) are true 3D arctic char, modelled in Baku (`baku/fish.js`, skin 1024 square):
`fish.vert` reads every second of the 33 by 71 points of each from `fish-shape.webp`. They live in
meters, 0.55 to 0.85 m long, so they are as small as the camera would see them. `place()` works out
where each is from the clock alone, so both walls agree: a school follows its leader's track over both
walls, now gliding, now beating hard, and the tail beats as fast as the fish swims; they lean into
turns. The school pays the music no mind (`dance` stays 0; `place()` can still mill them), but some
drums throw a fish out of the water, and one leaps every few seconds anyway, anywhere across both walls
and 12 to 55 m out (`leap()` in `World.qml`, `leapY()`). Two can be up at once, so time is cut in 3 s
turns that each take only their first leap: none is ever cut short. A leap: 4.2 m/s up, back in under
a second, nose following the arc;
`leap.vert` throws the splash, the lake rings. While music plays a leaper is a creature of light,
larger, in a color of its own (`leapNeon()`): it glows from within, shifting into a second color along
its body, a halo follows it through the air, its splash sparkles in its color and it lights the water.
A fish on the other wall is dropped at once, or omace would pay for it.

Time goes into a sine as `spin(k)`, `t * k` kept under one turn: Intel's chip loses the fine part of
a large angle, and on omace the song's line came out in steps.

In QML a property bound to an id of its own name binds to itself and stays empty.

## Type

One family in two faces: Instrument Sans for all that is read, Instrument Serif for the time where the picture is a landscape, a
painting or old brass (`clockFace` and `clockWeight` in `Wall.qml`; every other look gives the time one weight that goes with it).
Four sizes, in units of 3.6 to the millimetre: 52 for what is being done, 38 for readings, 36 for the day and for names, 25 for
labels. `Readings.qml` lays everything measured on one grid of three, made of `Cell.qml`, and `Wording.qml` names it, the same on
both walls. The fonts lie there as one file for each weight, because Qt does not take a weight from a variable font.

## The gaming look

`Arcade.qml` is a little world of 180 x 320 points. `shaders/arcade.frag` draws all of it into a texture of that size, sprites from
`scene/arcade.png` (made by `art/arcade.py`) included, so its cost hardly depends on what happens in it: about a fifth of the
graphics work of the lake. `arcade_out.frag` puts it on the screen, six pixels to a point, with the glow taken from the texture's
own mipmaps. `arcade_turn.frag` is the same with the old wall as a second picture, for the seconds in which one becomes the other.
The hero and the bugs are a few lines of script, moved with the wall's own clock. Text is Jersey 10 at whole multiples of its dots.

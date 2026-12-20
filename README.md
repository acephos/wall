# Wall

The wall display on omace (portrait) and acephos (landscape, to its right), an
Omarchy shell plugin. This folder is the source; each machine runs a copy in
`~/.config/omarchy/plugins/acephos.wall`, followed by `omarchy-restart-shell`.

`~/.config/omarchy/wall.json` gives a machine its part. omace:
`{"role": "main", "name": "omace", "peerName": "acephos", "listen": "100.64.0.1", "peer": "100.64.0.2", "port": 7667}`
acephos:
`{"role": "side", "name": "acephos", "peerName": "omace", "peer": "100.64.0.1", "port": 7667, "drop": 299}`

`drop` is how far the top of the side screen sits below the top of the main one,
3.6 to the millimetre. `link.py` connects the two over Tailscale.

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

`omace-gpu.service` measures omace's graphics load for the wall. The two hands
are from Michelangelo's Creation of Adam (public domain, Wikimedia Commons);
`art/compose.py` laid them out around the gap.

`"look"` in omace's `wall.json` picks the look for both machines at once: `calm`
(this painting), `eyes`, `ribbons`, `clockwork`, `prism`, `mercury` (the mountain
lake), `tectonic` or `synapse`; `wall look NAME` sets it. `eyes` is `Eyes.qml`: eyes
and mouths from `shaders/eyes.*`, all watching the bugs of `shaders/bugs.*`. One
bug flies for every chat at work, a chat that waits turns every eye red and at
you, and with each minute one great eye opens across both monitors. `Eerie.qml` is its clock, in Instrument Serif
(open licence, cut down to the digits).

The music is heard by `ear.c` on the main machine (built by `shaders/build.sh`,
run by `ear.sh`): every 20 ms the loudness of eight bands, and the moments a
drum, a note or a sharp sound begins, each stamped with when it sounded. The
speaker is later than that by `delay`, which PipeWire knows; both walls show a
sound at that moment by one clock, the main machine's, which `link.py` finds to a
few ms. `ear.c` also finds where the song is: players tell it about once a
second, so what counts is the moment it changes. If a speaker is later than it
says, `wall sync MS` in `wall.json` moves effects and lyrics together.

The eyes move by `kick`, `snap`, `loud` and `voice`; their lyrics are sung word
by word in the great mouth. `lyrics.py` takes the times from BetterLyrics,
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

The fish (`fish.*`) are true 3D bodies, not pictures: `fish.vert` reads one net of
17 by 71 points (every second one) for each of 22 from `fish-shape.webp`, bends it as it swims and
bends the light over it as water does. `place()` says where each one is from the
clock alone, so a shoal leaves one wall and enters the other; with music they turn
in a ring before each wall (`dance`). Two more leap, by the clock or with a drum
(`leap()` in `World.qml`), `leap.vert` throws the splash and the lake rings. A fish
on the other wall is dropped at once, or omace would pay for it.

In QML a property bound to an id of its own name binds to itself and stays empty.

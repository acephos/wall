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
(this painting), `eyes` or `ribbons`; `wall look NAME` sets it. `eyes` is `Eyes.qml`: eyes
and mouths from `shaders/eyes.*`, all watching the bugs of `shaders/bugs.*`. One
bug flies for every chat at work, a chat that waits turns every eye red and at
you, and with each minute one great eye opens across both monitors. `Eerie.qml` is its clock, in Instrument Serif
(open licence, cut down to the digits).

For a song, `World.qml` finds the drum hits in cava's beats (`listen`); both
walls get the same beats, so they find the same hits. Everything in the shaders
moves by `kick`, `snap`, `loud` and `voice`. Hits are at least 340 ms apart, so
it thumps and does not strobe. The lyrics are sung word by word in the great
mouth; `lyrics.py` takes their times from BetterLyrics, lrc.red, YouTube Music
(the very recording that plays) or LRCLIB.

`ribbons` is made for the two monitors as they stand, one tall and one wide:
eight silk ribbons fall down the tall one, turn a quarter circle around the
middle of the gap (`HUB` in `shaders/ribbons.glsl`) and run out level over the
wide one. `Ribbons.qml` is one mesh, shaped in the vertex shader, so it costs a
fraction of the other looks. A place on it is a lane and `u`, the way along the
bundle, which both walls share. During a song each ribbon is a band of the
sound: `World.recall` packs the last 2.4 seconds into eight matrices and the
ribbons carry them along, drum hits run down them as whips, the bright edge is
the song's place, and the ribbons part for the line that is sung. `Tower.qml`
is the tall wall's column beside them. Alone, the tall wall lets them fall
straight; with a song it keeps them at its edge.

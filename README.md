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

`omace-gpu.service` measures omace's graphics load for the wall. The two hands
are from Michelangelo's Creation of Adam (public domain, Wikimedia Commons);
`art/compose.py` laid them out around the gap.

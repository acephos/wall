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

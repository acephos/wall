#!/bin/bash
# Puts the wall on this computer, or on another one:  ./install.sh [HOST]
# After that `wall.service` keeps it on the empty desktop, and `wall` works from a terminal.
set -e
cd "$(dirname "$(realpath "$0")")"
[[ -x bin/paint && -x bin/wall ]] || blood/build.sh
to=.local/share/wall
if [[ -n ${1:-} ]]; then target=$1:$to; on=(ssh "$1"); else target=$HOME/$to; on=(sh -c); fi
"${on[@]}" "mkdir -p ~/$to ~/.local/bin ~/.config/systemd/user"
rsync -a --delete bin fonts scene god.webp adam.webp LICENSE wall.service desktop.lua "$target/"
"${on[@]}" "ln -sfn ~/$to/bin/wall ~/.local/bin/wall
cp ~/$to/wall.service ~/.config/systemd/user/
grep -q share/wall/desktop.lua ~/.config/hypr/hyprland.lua || printf '%s\\n' '' '-- What the wall asks of Hyprland, once it is there' 'local wall = loadfile(os.getenv(\"HOME\") .. \"/$to/desktop.lua\"); if wall then wall() end' >> ~/.config/hypr/hyprland.lua
systemctl --user daemon-reload
systemctl --user enable -q wall
systemctl --user restart wall"

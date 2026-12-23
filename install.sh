#!/bin/bash
# Puts the wall into the desktop of this computer, or of another one:  ./install.sh [HOST]
# Then restart the desktop bar there (omarchy-restart-shell), and `wall` works from a terminal too.
set -e
cd "$(dirname "$(realpath "$0")")"
[[ -x bin/wall ]] || blood/build.sh
[[ -x bin/paint ]] || paint/build.sh
to=.config/omarchy/plugins/acephos.wall
if [[ -n ${1:-} ]]; then target=$1:$to; on=(ssh "$1"); else target=$HOME/$to; on=(sh -c); fi
"${on[@]}" "mkdir -p ~/$to ~/.local/bin && ln -sfn ~/$to/bin/wall ~/.local/bin/wall"
rsync -a --delete --exclude .git --exclude .gitignore --exclude docs --exclude model --exclude blood --exclude /paint --exclude build.sh --exclude install.sh --exclude __pycache__ ./ "$target/"

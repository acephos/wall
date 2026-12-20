#!/bin/bash
# Compile the shaders after changing them.
set -e
cd "$(dirname "$0")"
for f in *.vert *.frag; do
  /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -O -o "$f.qsb" "$f"
done
# The ear is only needed where the music plays.
gcc -O2 -Wall -o ../ear ../ear.c -lm -lsystemd || echo "no ear: the wall will not hear the music"

#!/bin/bash
# Compile the shaders after changing them.
cd "$(dirname "$0")"
for name in paint light; do
  /usr/lib/qt6/bin/qsb --glsl "300 es,330" --hlsl 50 --msl 12 -O -o $name.frag.qsb $name.frag
done

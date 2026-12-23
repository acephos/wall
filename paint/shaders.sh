#!/bin/bash
# The drawings go into the program: shaders.blood is written from shaders/ by build.sh.
cd "$(dirname "$(realpath "$0")")"
{ echo "/// Written by shaders.sh from shaders/. Do not edit."; echo "namespace paint"
  for f in shaders/*.vert shaders/*.frag; do n=$(basename "$f" | tr a-z. A-Z_); printf '\nconst %s: str = r#"' "$n"; cat "$f"; printf '"#\n'; done; } > shaders.blood

#!/bin/bash
# The drawings go into the program: drawings.blood is written from drawings/ by build.sh, without what only we read, and packed.
# Each text has a number by its name there (stage.glsl is STAGE_GLSL); PIECES says where it begins. DO_X is "#define X".
cd "$(dirname "$(realpath "$0")")"
t=$(mktemp); at=0; n=1; places=0
echo "/// Written by drawings.sh from drawings/. Do not edit." > drawings.blood
echo "namespace wall" >> drawings.blood
add() { echo "const $1: u8 = $n" >> drawings.blood; at=$(stat -c %s "$t"); places+=", $at"; n=$((n + 1)); }
places="0, 0"
for f in drawings/*; do
  sed -E 's#[[:space:]]*//.*$##; s/^[[:space:]]+//; /^$/d' "$f" >> "$t"
  add "$(basename "$f" | tr a-z.- A-Z__)"
done
for d in OWN LAND BANK FALL LAKE EDGE SONG LINE SING TURN HAS_WAVE MODE_ALONE MODE_JOINED MODE_SONG MODE_FULL; do echo "#define $d" >> "$t"; add "DO_$d"; done
echo "const PIECES: [u32; $((n + 1))] = [$places]" >> drawings.blood
gzip -9nc "$t" > "$t.gz"
z=$(stat -c %s "$t.gz")
printf 'const PACKED: [u8; %d] = b"' $((z - 18)) >> drawings.blood
tail -c +11 "$t.gz" | head -c $((z - 18)) | od -An -v -tx1 | sed 's/ /\\x/g' | tr -d '\n' >> drawings.blood
echo '"' >> drawings.blood
rm "$t" "$t.gz"

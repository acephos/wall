#!/bin/bash
# The drawings go into the program: drawings.blood is written from drawings/ by build.sh, without what only we read.
cd "$(dirname "$(realpath "$0")")"
{ echo "/// Written by drawings.sh from drawings/. Do not edit."; echo "namespace wall"
  for f in drawings/*; do
    n=$(basename "$f" | tr a-z.- A-Z__)
    printf '\nconst %s: str = r#"' "$n"; sed -E 's#[[:space:]]*//.*$##; s/^[[:space:]]+//; /^$/d' "$f"; printf '"#\n'
  done; } > drawings.blood

#!/bin/bash
# Tests and builds the lyrics helper: duo run -m 2 --get lyrics -- ./build.sh
set -e
cd "$(dirname "$(realpath "$0")")"
blood=${BLOOD:-$(command -v blood || echo ~/.blood/bin/blood)}
"$blood" test
"$blood" build --release --opt z -o lyrics
strip lyrics
ls -l lyrics

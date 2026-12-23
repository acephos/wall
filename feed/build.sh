#!/bin/bash
# Tests and builds the wall's helper. On two computers: duo run -m 2 --get feed -- ./build.sh
set -e
blood=$(command -v blood || echo ~/.blood/bin/blood)
"$blood" test --release # without it, Blood 0.0.19 cannot link with GNU ld (blood#59)
"$blood" build --release -o feed
strip feed
ls -l feed

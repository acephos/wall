#!/bin/bash
# Tests and builds the wall's helper: duo run -m 2 --get bin/wall -- blood/build.sh
set -e
cd "$(dirname "$(realpath "$0")")"
blood=${BLOOD:-$(command -v blood || echo ~/.blood/bin/blood)}
mkdir -p ../bin
"$blood" test
"$blood" build --release --opt s -o ../bin/wall.new
strip ../bin/wall.new
mv ../bin/wall.new ../bin/wall
ls -l ../bin/wall

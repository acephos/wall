#!/bin/bash
# The ribbons' painter: bin/paint. Its drawings are in shaders/, and go into the program.
set -e
cd "$(dirname "$(realpath "$0")")"
./shaders.sh
~/.blood/bin/blood build --release --opt s -o ../bin/paint "$@"

#!/bin/bash
# Tests and builds the wall's two programs: duo run -m 3 --get bin -- blood/build.sh
#   bin/wall   the helper, which needs nothing but the C library
#   bin/paint  the wall itself, the same code with another beginning, and with the libraries for graphics and letters
set -e
cd "$(dirname "$(realpath "$0")")"
blood=${BLOOD:-$(command -v blood || echo ~/.blood/bin/blood)}
./drawings.sh
"$blood" pkg update >/dev/null # `image` goes with the compiler
screen=../.screen
mkdir -p ../bin $screen
rm -f $screen/*.blood
ln -f ./*.blood $screen/
rm $screen/package.blood
sed 's/name: "wall"/name: "screen"/; s/entry: "wall.main"/entry: "show.main"/; s/linux: Link { }/linux: Link { libs: ["EGL", "GLESv2", "gbm", "pangocairo-1.0", "pango-1.0", "cairo"] }/' package.blood > $screen/package.blood
cp package.lock $screen/
cat > $screen/show.blood <<'E2'
namespace show
pub fn main() -> u8 { provide { wall.G, wall.P, wall.C } { wall.shown() } }
E2
"$blood" test
"$blood" build --release --opt s -o ../bin/wall.new
(cd $screen && "$blood" build show.main --release --opt s -o ../bin/paint.new)
strip ../bin/wall.new ../bin/paint.new
mv ../bin/wall.new ../bin/wall
mv ../bin/paint.new ../bin/paint
ls -l ../bin/

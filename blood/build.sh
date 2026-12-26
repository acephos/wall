#!/bin/bash
# Tests and builds the wall's two programs: duo run -m 3 --get bin -- blood/build.sh
#   bin/wall   the helper, which needs nothing but the C library
#   bin/paint  the wall itself, the same code with another beginning, and with the libraries for graphics and letters
# `blood/build.sh trial` also builds bin/trial, which tries the helper from outside
set -e
cd "$(dirname "$(realpath "$0")")"
blood=${BLOOD:-$(command -v blood || echo ~/.blood/bin/blood)}
./drawings.sh
"$blood" test
# `--strip-blame` leaves out the name of every place where a program could stop, a tenth of it. When one stops, it still says
# why and with which numbers; the same build without the switch says where.
to=../.screen
rm -rf $to
mkdir -p ../bin $to/w
ln ./*.blood $to/w/
rm $to/w/{package,tests}.blood
cp package.blood $to/w/
cd $to/w
"$blood" build wall.main --release --opt z --strip-blame -o ../../bin/wall.new
sed -i 's/name: "wall"/name: "screen"/; s/entry: "wall.main"/entry: "show.main"/; s/linux: Link { }/linux: Link { libs: ["EGL", "GLESv2", "gbm", "pangocairo-1.0", "pango-1.0", "cairo"] }/' package.blood
cat > show.blood <<'E2'
namespace show
pub fn main() -> u8 { provide { wall.G, wall.P, wall.C } { wall.shown() } }
E2
"$blood" build show.main --release --opt s --strip-blame -o ../../bin/paint.new
if [[ ${1:-} == trial ]]; then
  sed -i 's/name: "screen"/name: "trial"/; s/entry: "show.main"/entry: "tried.main"/; s/libs: \[.*\]/libs: ["sqlite3"]/' package.blood
  cat > tried.blood <<'E2'
namespace tried
pub fn main() -> u8 { let all = provide { std.sys.Host } { std.os.args() }; provide { wall.C, wall.Q } { wall.trial(all) } }
E2
  "$blood" build tried.main --release --opt s --strip-blame -o ../../bin/trial
fi
cd ../../bin
strip wall.new paint.new
mv wall.new wall
mv paint.new paint
ls -l

import QtQuick
import qs.Commons

// A build or a test fills the line across both walls while it runs: from the main
// wall's end, over the gap, to the far end of the side wall. How far is judged by
// how long it usually takes; the first time nobody knows, and only the light runs.
Item {
  id: line
  property var wall: null
  property real from: 0   // where this screen starts along the whole line
  property real total: 0  // the length of the whole line, the gap included
  property real start: 93
  readonly property var job: wall.job
  readonly property real t: wall.world.t
  property var last: null // kept while the line fades
  onJobChanged: if (job) last = job
  onTChanged: if (job) follow()
  property real done: 0
  function follow() {
    var part = last && last.expect > 0 ? Math.max(0, wall.now() - last.began) / last.expect : 0
    // A run that takes longer than usual slows down before the end instead of standing there finished
    done = part < 0.85 ? part : 0.85 + 0.13 * (1 - Math.exp(-(part - 0.85) / 0.35))
  }
  property real reach: start + (total - start) * (job ? done : 1) - from
  Behavior on reach { enabled: !line.job; NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic } }

  height: 4
  clip: true
  opacity: job ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(line.job ? 420 : 1400); easing.type: Easing.OutCubic } }

  Rectangle { // done so far
    x: Math.max(0, line.start - line.from)
    width: Math.max(0, Math.min(line.width, line.reach) - x); height: 4
    color: line.wall.accent
  }
  Rectangle { // the light that runs along it, over both screens in 2.4 seconds
    readonly property real end: line.last && line.last.expect > 0 ? Math.max(line.start + 500, line.reach + line.from) : line.total
    width: 420; height: 4
    x: line.start - width + (end - line.start + width) * ((line.t % 2.4) / 2.4) - line.from
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Util.alpha(line.wall.brightInk, 0) }
      GradientStop { position: 0.92; color: Util.alpha(line.wall.brightInk, 0.95) }
      GradientStop { position: 1; color: Util.alpha(line.wall.brightInk, 0) }
    }
  }
}

import QtQuick
import qs.Commons

// One line of light that runs across both monitors. Each wall draws its own
// part of it. A pulse crosses every few seconds, timed by the system clock, so
// it leaves one screen as it enters the other.
Item {
  id: line

  property real from: 0         // where this screen starts along the whole line
  property real total: width    // length of the whole line, the gap included
  property real nodeX: 0        // this machine's end of the line
  property bool nodeFirst: true // the line runs right from the node, or left to it
  property bool linked: false
  property var world: null
  property real progress: -1    // how much of the song has played, or -1 for no song
  readonly property bool song: progress >= 0
  readonly property real start: 93 // the main wall's end of the whole line
  readonly property real head: start + (total - start) * Math.min(1, Math.max(0, progress)) - from
  property color ink: "white"
  property color accent: "white"

  readonly property bool crossing: visible && linked && !song && world.pulse >= 0
  readonly property real pulse: crossing ? total * world.pulse - from : 0

  // The strange wall draws the song's line itself, and the ribbons need none.
  readonly property bool given: world.wall.pour || (song && world.wall.strange)
  height: 2
  opacity: linked ? 1 : 0.6
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  // One shader draws all of it: moving Rectangles would have the renderer sort
  // and upload the wall's text again for every frame.
  ShaderEffect {
    visible: !line.given
    y: -28; width: parent.width; height: 58
    property vector2d size: Qt.vector2d(width, height)
    property real node: line.nodeX
    property real nodeFirst: line.nodeFirst ? 1 : 0
    property real linked: line.linked ? 1 : 0
    property real song: line.song ? 1 : 0
    property real head: line.song ? line.head : 0
    property real pulse: line.pulse
    property real way: !line.crossing ? 0 : line.world.rightward ? 1 : -1
    property real near: line.crossing ? Math.max(0, 1 - Math.abs(line.pulse - line.nodeX) / 260) : 0
    property color ink: line.ink
    property color accent: line.accent
    fragmentShader: Qt.resolvedUrl("shaders/line.frag.qsb")
  }
}

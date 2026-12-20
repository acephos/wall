import QtQuick
import qs.Commons

// One continuous line of light that runs across both monitors.
// For the 5 new architectural walls (clockwork, prism, mercury, tectonic, synapse),
// this renders a bespoke, theme-matched, real-time audio-reactive musical line
// (notes, bass strings, vocal swells, kick shockwaves, and signature playheads)
// spanning seamlessly from omace across the gap into acephos.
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
  property var cover: null
  property real tint: 0

  readonly property int style: {
    var lk = world && world.wall ? world.wall.look : ""
    if (lk === "clockwork") return 1
    if (lk === "prism") return 2
    if (lk === "mercury") return 3
    if (lk === "tectonic") return 4
    if (lk === "synapse") return 5
    return 0
  }

  readonly property bool crossing: visible && linked && !song && world.pulse >= 0
  readonly property real pulse: crossing ? total * world.pulse - from : 0

  // The strange wall draws the song's line itself, and the ribbons need none.
  readonly property bool given: world.wall.pour || (song && world.wall.strange)
  height: 2
  opacity: linked ? 1 : 0.6
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  ShaderEffect {
    visible: !line.given
    y: -56; width: parent.width; height: 112
    property vector2d size: Qt.vector2d(width, height)
    property real fromX: line.from
    property real node: line.nodeX
    property real nodeFirst: line.nodeFirst ? 1 : 0
    property real linked: line.linked ? 1 : 0
    property real song: line.song ? 1 : 0
    property real head: line.song ? line.head : 0
    property real pulse: line.pulse
    property real way: !line.crossing ? 0 : line.world.rightward ? 1 : -1
    property real near: line.crossing ? Math.max(0, 1 - Math.abs(line.pulse - line.nodeX) / 260) : 0
    property real style: line.style
    property real t: line.world.t
    property real kick: line.world.kick
    property real snap: line.world.snap
    property real voice: line.world.voice
    property real loud: line.world.loud
    property vector4d low: line.world.low
    property vector4d high: line.world.high
    property vector4d string0: line.world.string0
    property vector4d string1: line.world.string1
    property vector4d string2: line.world.string2
    property vector4d waves: line.world.waves
    property vector4d claps: line.world.claps
    property color ink: line.ink
    property color accent: line.accent
    property real tint: line.tint
    property var cover: line.cover
    fragmentShader: Qt.resolvedUrl("shaders/line.frag.qsb")
  }
}

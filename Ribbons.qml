import QtQuick
import qs.Commons

// The ribbon look: what falls down the portrait wall runs out over the
// landscape one. One mesh of eight strips; the shapes are in shaders/ribbons.*.
Item {
  id: ribbons
  property var world: null
  property vector2d off: Qt.vector2d(0, 0)
  property var cover: null
  property real tint: 0
  property bool level: false // the landscape wall: they always arrive
  property bool sung: false  // timed lyrics are shown between them

  property real part: sung ? 1 : 0
  Behavior on part { NumberAnimation { duration: Style.duration(900); easing.type: Easing.InOutCubic } }
  property real slim: !level && world.song > 0 && !world.wall.songAcross ? 1 : 0
  Behavior on slim { NumberAnimation { duration: Style.duration(700); easing.type: Easing.InOutCubic } }

  ShaderEffect {
    anchors.fill: parent
    readonly property real t: ribbons.world.t
    readonly property real bend: ribbons.level ? 1 : ribbons.world.bond * (1 - ribbons.slim)
    readonly property real slim: ribbons.slim
    readonly property real part: ribbons.part
    readonly property real song: ribbons.world.song
    readonly property real energy: ribbons.world.energy
    readonly property real alarm: ribbons.world.alarm
    readonly property real head: ribbons.world.position * (ribbons.slim > 0.5 ? 1920 : 2912)
    readonly property real kick: ribbons.world.kick
    readonly property real voice: ribbons.world.voice
    readonly property real phase: ribbons.world.phase
    readonly property real light: 0.92
    readonly property real tint: ribbons.tint
    readonly property vector2d off: ribbons.off
    readonly property vector2d span: ribbons.level ? Qt.vector2d(790, 3030) : Qt.vector2d(-30, bend > 0.99 ? 880 : 1960)
    readonly property vector4d waves: ribbons.world.waves
    readonly property vector4d news: ribbons.world.news
    readonly property matrix4x4 h0: ribbons.world.past[0]
    readonly property matrix4x4 h1: ribbons.world.past[1]
    readonly property matrix4x4 h2: ribbons.world.past[2]
    readonly property matrix4x4 h3: ribbons.world.past[3]
    readonly property matrix4x4 h4: ribbons.world.past[4]
    readonly property matrix4x4 h5: ribbons.world.past[5]
    readonly property matrix4x4 h6: ribbons.world.past[6]
    readonly property matrix4x4 h7: ribbons.world.past[7]
    property var cover: ribbons.cover
    mesh: GridMesh { resolution: Qt.size(1, 8 * 132 - 1) }
    vertexShader: Qt.resolvedUrl("shaders/ribbons.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/ribbons.frag.qsb")
  }
}

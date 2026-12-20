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
  Behavior on part { NumberAnimation { duration: Style.duration(500); easing.type: Easing.OutCubic } }
  // How far the song's edge runs: over both walls, or over this one by itself
  property real reach: level || world.wall.songAcross ? 2912 : 905
  Behavior on reach { NumberAnimation { duration: Style.duration(450); easing.type: Easing.OutCubic } }
  // Where the song was, kept while it fades away
  property real place: 0
  Binding { target: ribbons; property: "place"; value: ribbons.world.position; when: ribbons.world.wall.songLight; restoreMode: Binding.RestoreNone }

  ShaderEffect {
    anchors.fill: parent
    readonly property real t: ribbons.world.t
    readonly property real part: ribbons.part
    readonly property real song: ribbons.world.song
    readonly property real energy: ribbons.world.energy
    readonly property real alarm: ribbons.world.alarm
    readonly property real head: ribbons.place * ribbons.reach
    readonly property real kick: ribbons.world.kick
    readonly property real voice: ribbons.world.voice
    readonly property real snap: ribbons.world.snap
    readonly property real spark: ribbons.world.spark
    readonly property real light: 0.90 + ribbons.world.song * (ribbons.world.loud - 0.5) * 0.16
    readonly property real tint: ribbons.tint
    readonly property vector2d off: ribbons.off
    readonly property vector2d span: ribbons.level ? Qt.vector2d(790, 3030) : Qt.vector2d(-30, 890)
    readonly property vector4d waves: ribbons.world.waves
    readonly property vector4d news: ribbons.world.news
    readonly property vector4d low: ribbons.world.low
    readonly property vector4d high: ribbons.world.high
    readonly property vector4d drum: ribbons.world.drum
    readonly property vector4d string0: ribbons.world.string0
    readonly property vector4d string1: ribbons.world.string1
    readonly property vector4d string2: ribbons.world.string2
    readonly property vector4d lamp0: ribbons.world.lamp0
    readonly property vector4d lamp1: ribbons.world.lamp1
    readonly property vector4d lamp2: ribbons.world.lamp2
    readonly property vector4d claps: ribbons.world.claps
    property var cover: ribbons.cover
    mesh: GridMesh { resolution: Qt.size(1, 8 * 190 - 1) }
    vertexShader: Qt.resolvedUrl("shaders/ribbons.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/ribbons.frag.qsb")
  }
}

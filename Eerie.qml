import QtQuick

// The time on the strange wall: one quiet typeface, drawn once a minute and
// then only lit and swayed by its shader.
Item {
  id: eerie
  property var wall: null
  property string text: ""
  property vector2d off: Qt.vector2d(0, 0) // its place in the world
  property vector2d home: Qt.vector2d(0, 0)

  property real middle: 0 // 1: centered in its place, over a song's cover
  // Room around the digits for their shadow and sway
  readonly property int room: 48
  Item {
    id: sheet
    x: -eerie.room; y: -eerie.room; width: eerie.width + 2 * eerie.room; height: eerie.height + 2 * eerie.room
    Text {
      x: eerie.room + 4 + eerie.middle * ((eerie.width - implicitWidth + 14) / 2 - 4)
      textFormat: Text.PlainText
      renderType: Text.CurveRendering
      text: eerie.text
      color: "white"
      font.family: eerie.wall.serif
      font.pixelSize: 468
      font.letterSpacing: 14
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: 4
    }
  }
  ShaderEffectSource { id: drawn; sourceItem: sheet; hideSource: true; visible: false; smooth: true }
  ShaderEffect {
    anchors.fill: sheet
    readonly property var world: eerie.wall.world
    property var digits: drawn
    readonly property real t: world.t
    readonly property real bond: world.bond
    readonly property real energy: world.energy
    readonly property real song: world.song
    readonly property vector2d off: Qt.vector2d(eerie.off.x - eerie.room, eerie.off.y - eerie.room)
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property vector2d home: eerie.home
    readonly property vector4d low: world.low
    readonly property vector4d waves: world.waves
    readonly property vector4d strikes: world.strikes
    readonly property vector2d from: world.from
    readonly property real lineY: world.stringY
    readonly property real ends: world.ends
    readonly property real head: world.head
    readonly property real kick: world.kick
    readonly property real snap: world.snap
    readonly property real turn: world.turn
    readonly property real loud: world.loud
    readonly property vector4d sing: shade
    readonly property real lipsTall: 0
    // Not used, but the shader's block has them
    readonly property vector4d high: world.high
    readonly property vector4d news: world.news
    readonly property vector4d shade: Qt.vector4d(0, 0, 0, 0)
    readonly property vector4d stops: shade
    readonly property real alarm: 0
    vertexShader: Qt.resolvedUrl("shaders/clock.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/clock.frag.qsb")
  }
}

import QtQuick

// The strange look: eyes and mouths over both walls, and the bugs they watch.
// One opaque pass for all of it, and a mesh of thin strips for the bugs.
Item {
  id: eyes
  property var world: null
  property vector2d off: Qt.vector2d(0, 0)
  property vector4d shade: Qt.vector4d(0, 0, 0, 0)
  property vector4d stops: Qt.vector4d(0.3, 0.6, 0, 0)
  property var cover: null

  component Pass: ShaderEffect {
    readonly property real t: eyes.world.t
    readonly property real bond: eyes.world.bond
    readonly property real energy: eyes.world.energy
    readonly property real song: eyes.world.song
    readonly property real alarm: eyes.world.alarm
    readonly property vector2d off: eyes.off
    readonly property vector2d size: Qt.vector2d(width, height)
    // The great eye sits between the monitors, or in the middle of one alone.
    readonly property vector2d home: {
      var alone = Qt.vector2d(eyes.off.x + width / 2, eyes.off.x > 0 ? eyes.off.y + 440 : 640)
      var both = eyes.world.touch
      return Qt.vector2d(alone.x + (both.x - alone.x) * bond, alone.y + (both.y - alone.y) * bond)
    }
    readonly property vector4d low: eyes.world.low
    readonly property vector4d high: eyes.world.high
    readonly property vector4d news: eyes.world.news
    readonly property vector4d shade: eyes.shade
    readonly property vector4d stops: eyes.stops
    anchors.fill: parent
  }
  Pass {
    property var cover: eyes.cover
    vertexShader: Qt.resolvedUrl("shaders/eyes.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/eyes.frag.qsb")
    blending: false
  }
  Pass {
    mesh: GridMesh { resolution: Qt.size(1, 4 * 52 - 1) }
    vertexShader: Qt.resolvedUrl("shaders/bugs.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/bugs.frag.qsb")
  }
}

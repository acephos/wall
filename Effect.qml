import QtQuick

// One of the shared shaders, seen through this screen.
ShaderEffect {
  property var world: null
  property vector2d off: Qt.vector2d(0, 0)
  property vector2d size: Qt.vector2d(width, height)
  property vector4d drips: Qt.vector4d(0, 1, 0, 1)
  property vector4d halo: Qt.vector4d(0, 0, 1, 0)
  property vector4d shade: Qt.vector4d(0, 0, 0, 0)
  property vector4d stops: Qt.vector4d(0.3, 0.6, 0, 0)
  property var picture: null
  property var together: null

  readonly property real t: world.t
  readonly property real bond: world.bond
  readonly property real energy: world.energy
  readonly property real song: world.song
  readonly property real head: world.head
  readonly property real lineY: world.stringY
  readonly property real ends: world.ends
  readonly property vector4d low: world.low
  readonly property vector4d high: world.high
  readonly property vector4d news: world.news
  readonly property vector2d touch: world.touch
  readonly property vector2d from: world.from
  blending: picture === null
}

import QtQuick

// Behind the ribbons while a song plays: its cover, out of focus and in the
// dark, as one picture over both monitors. It never gets bright enough to
// compete with what is in front of it.
ShaderEffect {
  property var world: null
  property var cover: null
  property vector2d off: Qt.vector2d(0, 0)
  readonly property vector2d size: Qt.vector2d(width, height)
  property real fade: 0
  readonly property real t: world.t
  readonly property real warm: world.loud * world.song
  blending: false
  fragmentShader: Qt.resolvedUrl("shaders/backdrop.frag.qsb")
}

import QtQuick

// One single opaque pass for paint, cover light, world light, shading and dimming.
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
  property var cover: null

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

  // Only include wave bend/burst code during the ~4.35 s a wave crosses.
  readonly property bool waveActive: (t % 60) < 4.35 || (news.z >= 0 && news.z <= 4.35)
  readonly property string variant:
    song >= 1.0 && stops.w >= 1.0 ? (waveActive ? "wall_song_w" : "wall_song")
    : song <= 0.0 && stops.w <= 0.0 && bond >= 1.0 ? (waveActive ? "wall_joined_w" : "wall_joined")
    : song <= 0.0 && stops.w <= 0.0 && bond <= 0.0 ? (waveActive ? "wall_alone_w" : "wall_alone")
    : "wall_full"

  vertexShader: Qt.resolvedUrl("shaders/" + variant + ".vert.qsb")
  fragmentShader: Qt.resolvedUrl("shaders/" + variant + ".frag.qsb")
  blending: false
}

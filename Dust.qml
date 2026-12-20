import QtQuick

// Drifting dust drawn as tiny additive quads via a degenerate-bridge GridMesh,
// keeping the exact same hash cells and positions at ~0.5% of the pixel cost.
ShaderEffect {
  property var world: null
  property vector2d off: Qt.vector2d(0, 0)
  property vector2d size: Qt.vector2d(width, height)

  readonly property real t: world.t
  readonly property real dustGain: (0.55 + 0.5 * world.energy + world.song * world.low.x) * (1.0 - world.dim)

  readonly property int nx0: Math.ceil((width + 80) / 150) + 2
  readonly property int ny0: Math.ceil((height + 32) / 150) + 2
  readonly property int nx1: Math.ceil((width + 80) / 95) + 2
  readonly property int ny1: Math.ceil((height + 32) / 95) + 2
  readonly property vector4d grid: Qt.vector4d(nx0, ny0, nx1, ny1)
  readonly property int rowCount: 4 * (nx0 * ny0 + nx1 * ny1) - 1
  readonly property real totalRows: rowCount

  mesh: GridMesh { resolution: Qt.size(1, Math.max(1, rowCount)) }
  vertexShader: Qt.resolvedUrl("shaders/dust.vert.qsb")
  fragmentShader: Qt.resolvedUrl("shaders/dust.frag.qsb")
  blending: true
}

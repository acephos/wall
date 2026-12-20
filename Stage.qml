import QtQuick
import qs.Commons

// Unified GPU stage renderer for the 5 architectural dual-monitor looks:
// clockwork, prism, mercury, tectonic, synapse.
// Each look stays warm with 0% GPU cost when visible === false, allowing
// single-frame (<16ms) live switching across both monitors simultaneously.
Item {
  id: stage
  property var world: null
  property string look: ""
  property vector2d off: Qt.vector2d(0, 0)
  property var cover: null
  property real tint: 0
  property bool level: false // true on acephos (wide), false on omace (tall)
  property bool sung: false  // true when synced lyrics are active on acephos

  property real sungFade: sung ? 1 : 0
  Behavior on sungFade { NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic } }

  // Real Icelandic astrophotography plates for Mercury (alpine waterfall + mirror lake)
  Image {
    id: alpinePlate
    anchors.fill: parent
    source: Qt.resolvedUrl(stage.level ? "alpine_wide.webp" : "alpine_tall.webp")
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    visible: false
    layer.enabled: true
    layer.smooth: true
    layer.textureSize: stage.level ? Qt.size(2160, 1440) : Qt.size(1080, 1920)
  }

  component StageShader: ShaderEffect {
    required property string name
    anchors.fill: parent
    visible: stage.look === name
    readonly property vector2d off: stage.off
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property real t: stage.world.t
    readonly property real bond: stage.world.bond
    readonly property real energy: stage.world.energy
    readonly property real alarm: stage.world.alarm
    readonly property real song: stage.world.song
    readonly property real sung: stage.sungFade
    readonly property real tint: stage.tint
    readonly property real pos: stage.world.position
    readonly property real kick: stage.world.kick
    readonly property real snap: stage.world.snap
    readonly property real voice: stage.world.voice
    readonly property real loud: stage.world.loud
    readonly property real lineY: stage.world.lineY
    readonly property real side: stage.level ? 1 : 0
    readonly property vector4d low: stage.world.low
    readonly property vector4d high: stage.world.high
    readonly property vector4d waves: stage.world.waves
    readonly property vector4d strikes: stage.world.strikes
    readonly property vector4d drum: stage.world.drum
    readonly property vector4d claps: stage.world.claps
    readonly property vector4d news: stage.world.news
    property var cover: stage.cover
    fragmentShader: Qt.resolvedUrl("shaders/" + name + ".frag.qsb")
  }

  StageShader { name: "clockwork" }
  StageShader { name: "prism" }
  StageShader {
    name: "mercury"
    property var scene: alpinePlate
  }
  StageShader { name: "tectonic" }
  StageShader { name: "synapse" }
}

import QtQuick
import qs.Commons

// The looks that fill both monitors: clockwork, prism, tectonic and synapse,
// one shader each, and mercury, the mountain lake in Scene.qml.
// A look that is not chosen is hidden and costs nothing on the GPU.
Item {
  id: stage
  property var world: null
  property string look: ""
  property vector2d off: Qt.vector2d(0, 0)
  property var cover: null
  property real tint: 0
  property var words: null // what is sung, for a look that draws it itself
  property vector4d board: Qt.vector4d(0, 0, 1, 1)
  property bool level: false // true on acephos (wide), false on omace (tall)
  property bool sung: false  // true when synced lyrics are active on acephos

  // Soon after the wall starts, each look is drawn for a moment, too faint to see, so its shaders,
  // meshes and pictures are already on the graphics card the first time it is chosen. Then a
  // switch shows on the next frame on both walls, instead of the first one stalling for its upload.
  property string warming: ""
  readonly property var warmList: ["prism", "mercury", "clockwork", "tectonic", "synapse"]
  property int warmNext: 0
  property int warmTries: 0
  onWarmingChanged: if (warming !== "" && world && world.wall) world.wall.probe("warm " + warming)
  function shows(name) { return look === name || warming === name }
  function fade(name) { return look === name ? 1 : 0.002 }
  Timer {
    id: warmUp
    interval: 26000 // after the scene's pictures have loaded (Scene.qml, 20 s)
    running: true
    onTriggered: {
      if (stage.warming !== "") { stage.warming = ""; interval = 500; restart(); return }
      while (stage.warmNext < stage.warmList.length && stage.warmList[stage.warmNext] === stage.look) stage.warmNext++
      if (stage.warmNext >= stage.warmList.length) return
      var name = stage.warmList[stage.warmNext]
      if (name === "mercury" && !lake.ready && stage.warmTries++ < 20) { interval = 3000; restart(); return }
      stage.warmNext++
      stage.warming = name
      interval = 160
      restart()
    }
  }

  property real sungFade: sung ? 1 : 0
  Behavior on sungFade { NumberAnimation { duration: Style.duration(420); easing.type: Easing.OutCubic } }

  component StageShader: ShaderEffect {
    required property string name
    anchors.fill: parent
    visible: stage.shows(name)
    opacity: stage.fade(name)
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

  // The lake sets the words in a lighter weight: shape its letters once too, while it warms.
  Text {
    visible: stage.warming === "mercury"
    opacity: 0.002
    textFormat: Text.PlainText
    renderType: Text.CurveRendering
    font.family: stage.world && stage.world.wall ? stage.world.wall.face : ""
    font.weight: Font.DemiBold
    font.pixelSize: 84
    font.letterSpacing: -1.5
    width: parent.width; wrapMode: Text.WrapAnywhere
    text: "abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ 0123456789 .,'’!?-()&:;\""
  }

  StageShader { name: "clockwork" }
  StageShader { name: "prism" }
  Scene {
    id: lake
    anchors.fill: parent
    visible: stage.shows("mercury")
    opacity: stage.fade("mercury")
    on: stage.look === "mercury"
    drawAll: stage.warming === "mercury"
    world: stage.world; off: stage.off; cover: stage.cover; tint: stage.tint; level: stage.level; sung: stage.sungFade; words: stage.words; board: stage.board
  }
  StageShader { name: "tectonic" }
  StageShader { name: "synapse" }
}

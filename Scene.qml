import QtQuick
import qs.Commons

// The water wall. The land is modelled in 3D and rendered beforehand, one light
// at a time (see model/); sky, water, fall, spray, trees and all light on them
// are worked out live, as one picture over both monitors.
Item {
  id: scene
  property var world: null
  property vector2d off: Qt.vector2d(0, 0)
  property var cover: null
  property real tint: 0
  property bool level: false // the landscape wall
  property real sung: 0
  property var words: null   // what is sung, as a picture, and where it stands
  property vector4d board: Qt.vector4d(0, 0, 1, 1)
  property bool on: false    // the look that is chosen
  property bool drawAll: false // while it warms: the parts that only show with a song too
  readonly property string side: level ? "wide" : "tall"

  component Part: ShaderEffect {
    readonly property real t: scene.world.t
    readonly property real song: scene.world.song
    readonly property real tint: scene.tint
    readonly property real sung: scene.sung
    readonly property real loud: scene.world.loud
    readonly property real voice: scene.world.voice
    readonly property real kick: scene.world.kick
    readonly property real snap: scene.world.snap
    readonly property real alarm: scene.world.alarm
    readonly property real energy: scene.world.energy
    readonly property real level: scene.level ? 1 : 0
    property vector4d area: Qt.vector4d(0, 0, 1, 1)
    property vector2d off: scene.off
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property vector4d box: scene.level ? Qt.vector4d(1134, 299, 2160, 901) : Qt.vector4d(0, 0, 1080, 1060)
    readonly property vector4d board: scene.board
    readonly property vector4d low: scene.world.soft0
    readonly property vector4d high: scene.world.soft1
    readonly property vector4d drum: scene.world.drum
    readonly property vector4d rings0: scene.world.rings0
    readonly property vector4d rings1: scene.world.rings1
    readonly property vector4d drops0: scene.world.drops0
    readonly property vector4d drops1: scene.world.drops1
    readonly property vector4d drops2: scene.world.drops2
    readonly property vector4d leaps: scene.world.leaps
    readonly property vector4d leaps2: scene.world.leaps2
    readonly property real dance: scene.world.dance
    readonly property var cover: scene.cover
    readonly property var grain: grainMap
    vertexShader: Qt.resolvedUrl("shaders/scene.vert.qsb")
  }
  // Loaded a little after the start even when another look shows, so the first switch here is at once
  property bool warm: false
  Timer { interval: 20000; running: true; onTriggered: scene.warm = true }
  component Plate: Image {
    required property string name
    source: scene.on || scene.warm || status === Image.Ready ? Qt.resolvedUrl("scene/" + name + ".webp") : ""
    asynchronous: true
    visible: false
  }
  Plate { id: litMap; name: scene.side + "-lit"; mipmap: true } // blurred, it says how near the bank is
  Plate { id: toneMap; name: scene.side + "-tone" }
  Plate { id: lifeMap; name: scene.side + "-life" }
  Plate { id: litBelowMap; name: scene.side + "-below-lit" }
  Plate { id: toneBelowMap; name: scene.side + "-below-tone" }
  Plate { id: flowMap; name: "flow"; smooth: false }
  Plate { id: bedMap; name: "bed"; smooth: false }
  Plate { id: fishShape; name: "fish-shape"; smooth: false }
  Plate { id: fishSkin; name: "fish-skin"; mipmap: true }
  Plate { id: noise; name: "grain"; width: 512; height: 512; visible: true }
  onReadyChanged: if (scene.world && scene.world.wall) scene.world.wall.probe("scene " + ready)
  readonly property bool ready: [litMap, toneMap, lifeMap, litBelowMap, toneBelowMap, flowMap, bedMap, noise, fishShape, fishSkin].every(function(p) { return p.status === Image.Ready })
  ShaderEffectSource {
    id: grainMap
    width: 512; height: 512; visible: false
    sourceItem: noise; hideSource: true // live: it is only drawn again when it changes, which it never does
    wrapMode: ShaderEffectSource.Repeat; mipmap: true; smooth: true; textureSize: Qt.size(512, 512)
  }

  component View: Part { // one piece of what the camera sees, in world units
    required property string name
    property int rows: 1
    property real x0: scene.off.x
    property real x1: scene.off.x + scene.width
    property real y0: 0
    property real y1: 880
    area: Qt.vector4d(x0, y0, x1, y1)
    anchors.fill: parent
    visible: scene.ready
    blending: false
    mesh: GridMesh { resolution: Qt.size(Math.round((x1 - x0) / (rows > 1 ? 7 : 3)), rows) } // strips along the rays of the aurora
    fragmentShader: Qt.resolvedUrl("shaders/" + name + ".frag.qsb")
    readonly property var lit: litMap
    readonly property var tone: toneMap
    readonly property var life: lifeMap
    readonly property var litBelow: litBelowMap
    readonly property var toneBelow: toneBelowMap
    readonly property var flow: flowMap
    readonly property var bed: bedMap
    readonly property var words: scene.words
  }
  readonly property real shore: level ? 1202 : 1094 // no land below this
  View { name: "fall"; visible: scene.ready && !scene.level; x0: 102; y0: 212; x1: 652 }
  View { name: "mouth"; visible: scene.ready && !scene.level; x0: 102; y0: 880; x1: 652; y1: scene.shore; rows: 22 }
  View { name: "land" }
  View { name: "shore"; y0: 880; y1: scene.shore; rows: 22 }
  View { name: "lake"; y0: scene.shore; y1: 1920; rows: 24 }
  Part {
    anchors.fill: parent
    visible: scene.ready && !scene.level
    mesh: GridMesh { resolution: Qt.size(1, 4 * 780 - 1) } // four rows to a drop
    vertexShader: Qt.resolvedUrl("shaders/spray.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/spray.frag.qsb")
  }
  Part { // the shoals
    anchors.fill: parent
    visible: scene.ready
    readonly property var shape: fishShape
    readonly property var skin: fishSkin
    mesh: GridMesh { resolution: Qt.size(16, 28 * 71 - 1) } // 24 fish, then a skin of light for each of the four leapers
    vertexShader: Qt.resolvedUrl("shaders/fish.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/fish.frag.qsb")
  }
  Part {
    anchors.fill: parent
    visible: scene.ready && (scene.drawAll || scene.world.leaps.x >= 0 || scene.world.leaps.z >= 0 || scene.world.leaps2.x >= 0 || scene.world.leaps2.z >= 0)
    mesh: GridMesh { resolution: Qt.size(1, 4 * 560 - 1) }
    vertexShader: Qt.resolvedUrl("shaders/leap.vert.qsb")
    fragmentShader: Qt.resolvedUrl("shaders/spray.frag.qsb")
  }
}

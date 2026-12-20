import QtQuick
import QtQuick.Effects
import qs.Commons

// The playing song's cover as soft light. It is one picture across both
// monitors; each wall samples its own part of the single 412x240 blurred
// texture inside the merged wall shader instead of drawing a second pass.
Item {
  id: air
  property string art: ""
  property bool on: false
  property real fromX: 0
  property real fromY: 0
  readonly property bool lit: on && cover.status === Image.Ready
  readonly property alias source: light

  property real fade: lit ? 1 : 0
  Behavior on fade { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  Item {
    id: blurred
    width: 412; height: 240
    visible: air.fade > 0.01 || settle.running
    Image {
      id: cover
      anchors.fill: parent
      source: air.art
      sourceSize: Qt.size(412, 412)
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      visible: false
      onStatusChanged: if (status === Image.Ready) settle.restart()
    }
    Loader {
      anchors.fill: parent
      active: settle.running
      sourceComponent: MultiEffect { source: cover; autoPaddingEnabled: false; blurEnabled: true; blurMax: 64; blur: 1; saturation: 0.2 }
    }
  }
  ShaderEffectSource {
    id: light
    width: 412; height: 240
    visible: false
    sourceItem: blurred
    hideSource: true
    live: settle.running
    smooth: true
    textureSize: Qt.size(412, 240)
  }
  Timer { id: settle; interval: 600 }
}

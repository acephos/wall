import QtQuick
import QtQuick.Effects
import qs.Commons

// The playing song's cover as soft light. It is one picture across both
// monitors; each wall shows its own part of it. It is blurred once for each
// cover, small, and then only drawn large.
Item {
  id: air
  property string art: ""
  property bool on: false
  property real fromX: 0 // where this screen sits in the whole picture
  property real fromY: 0
  readonly property bool lit: on && cover.status === Image.Ready

  clip: true
  opacity: lit ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  Item {
    id: blurred
    width: 412; height: 240
    visible: air.visible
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
    x: -air.fromX; y: -air.fromY
    width: 412 * 8; height: 240 * 8
    sourceItem: blurred
    hideSource: true
    live: settle.running
    smooth: true
    textureSize: Qt.size(412, 240)
  }
  Timer { id: settle; interval: 600 }
}

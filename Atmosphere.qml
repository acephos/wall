import QtQuick
import QtQuick.Effects
import qs.Commons

// The playing song's cover as soft light. It is one picture across both
// monitors; each wall samples its own part of the single 412x240 blurred
// texture inside the wall shaders instead of blurring every frame.
Item {
  id: air
  property string art: ""
  property bool on: false
  property bool active: true
  property real fromX: 0
  property real fromY: 0
  readonly property bool lit: on && art !== "" && cover.status === Image.Ready
  readonly property alias source: light

  property real fade: lit ? 1 : 0
  Behavior on fade { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  // Capture only while the host window is actually visible & painting; if the
  // cover finished loading while another window covered the wall, re-capture as
  // soon as the wall returns so the FBO never freezes on an uninitialized black frame.
  function capture() {
    if (air.active && air.lit) {
      settle.restart()
      light.scheduleUpdate()
    }
  }
  onLitChanged: capture()
  onActiveChanged: capture()
  onArtChanged: capture()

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
      onStatusChanged: if (status === Image.Ready) air.capture()
    }
    MultiEffect {
      anchors.fill: parent
      source: cover
      visible: air.lit
      autoPaddingEnabled: false
      blurEnabled: true
      blurMax: 64
      blur: 1
      saturation: 0.2
    }
  }
  ShaderEffectSource {
    id: light
    width: 412; height: 240
    visible: false
    sourceItem: blurred
    hideSource: true
    live: air.active && settle.running
    smooth: true
    textureSize: Qt.size(412, 240)
  }
  Timer {
    id: settle
    interval: 850
    onTriggered: if (air.active && air.lit) light.scheduleUpdate()
  }
}

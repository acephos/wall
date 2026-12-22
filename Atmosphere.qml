import QtQuick
import QtQuick.Effects
import qs.Commons

// The playing song's cover as soft light. It is one picture across both
// monitors; each wall samples its own part of the single 412x240 blurred
// texture inside the wall shaders instead of blurring every frame.
// A new cover is loaded behind the one shown, which stays until the new one is
// ready, and then they cross over at switchAt: the main wall picks that moment
// and both walls keep it, so they change together and never go dark between songs.
Item {
  id: air
  property string art: ""
  property bool on: false
  property bool active: true
  property double switchAt: 0 // by this machine's clock
  property real fromX: 0
  property real fromY: 0
  component Cover: Image {
    required property int which
    // Square, its middle across the strip: the same picture as the cover's, so it is fetched once
    width: 412; height: 412; y: -86
    sourceSize: Qt.size(544, 544)
    asynchronous: true
    opacity: air.front === which ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(500); easing.type: Easing.OutCubic } }
    onStatusChanged: if (status === Image.Ready && air.front !== which && String(source) === air.art) air.ready()
  }
  signal swapped()
  signal loaded(string url)
  property int front: 0
  property string shownArt: ""
  readonly property bool lit: on && shownArt !== ""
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
  // A pause keeps the light, so it comes back at once; after 15 s of silence the next song starts from dark
  onOnChanged: if (on) forget.stop(); else forget.restart()
  Timer { id: forget; interval: 15000; onTriggered: if (!air.on) air.shownArt = "" }
  onArtChanged: load()
  Component.onCompleted: load()
  function load() {
    if (art === "" || art === shownArt) return // between songs the last cover stays
    var back = front === 0 ? b : a
    if (String(back.source) !== art) back.source = art
    else if (back.status === Image.Ready) ready()
  }
  function ready() {
    loaded(art)
    if (switchAt <= 0) return // the moment is named once both walls have it
    var wait = switchAt - Date.now()
    if (wait > 4 && wait < 3000) { swap.interval = wait; swap.restart() } else swap.go()
  }
  onSwitchAtChanged: {
    var back = front === 0 ? b : a
    if (switchAt > 0 && art !== "" && art !== shownArt && back.status === Image.Ready && String(back.source) === art) ready()
  }
  Timer {
    id: swap
    onTriggered: go()
    function go() {
      var back = air.front === 0 ? b : a
      if (back.status !== Image.Ready || String(back.source) !== air.art) return
      air.front = 1 - air.front
      air.shownArt = air.art
      air.capture()
      air.swapped()
    }
  }

  Item {
    id: blurred
    width: 412; height: 240
    visible: air.fade > 0.01 || settle.running
    Item {
      id: pair
      anchors.fill: parent
      visible: false
      layer.enabled: true
      Cover { id: a; which: 0 }
      Cover { id: b; which: 1 }
    }
    MultiEffect {
      anchors.fill: parent
      source: pair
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
    interval: 850 // longer than the crossing over, which it keeps live
    onTriggered: if (air.active && air.lit) light.scheduleUpdate()
  }
}

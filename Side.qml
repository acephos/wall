import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Commons as Commons

// The landscape wall beside the main one. Both use the same units (3.6 to the
// millimetre), so type is the same size on both monitors and everything placed
// from `lineY` sits level with its counterpart across the gap.
Item {
  id: side

  property var wall: null       // Wall.qml: palette, strings, feed and link
  property bool active: true
  readonly property var feed: wall.feed
  readonly property var link: wall.link
  readonly property var music: link.linked ? link.music : null
  // The main wall shows the time for both.
  readonly property bool joined: link.linked && link.shown && !music
  // And while it plays a song, this one is the stage.
  readonly property bool duet: link.shown && music !== null
  property int position: 0
  readonly property int second: Math.floor(position / 1000)
  function follow() {
    position = !music ? 0 : music.playing ? Math.max(0, wall.now() - (Date.now() - wall.beganAt < 2500 ? wall.began : music.began)) : music.at
    wall.sidePosition = music && music.length > 0 ? position / music.length : 0
    wall.sidePosMs = position
  }
  onMusicChanged: follow()
  Connections { target: side.wall.world; enabled: side.music !== null && side.music.playing; function onTChanged() { side.follow() } }
  function duration(ms) {
    var seconds = Math.floor(ms / 1000)
    return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
  }
  readonly property real lineY: wall.lineY - wall.conf.drop
  readonly property var chats: feed.agents.active.slice(0, 2)
  readonly property int more: feed.agents.total - chats.length
  readonly property real margin: 84
  readonly property real rise: wall.pour ? 58 : 0 // ribbons hide LinkLine; staged walls keep LinkLine cleanly above chats

  component Label: Text {
    textFormat: Text.PlainText
    color: side.wall.ink
    font.family: side.wall.face
    font.pixelSize: 30
    elide: Text.ElideRight
    maximumLineCount: 1
  }
  component Digits: Text {
    textFormat: Text.PlainText
    renderType: Text.CurveRendering
    color: side.wall.ink
    font.family: side.wall.face
    font.pixelSize: 390
    font.letterSpacing: -18
    font.features: ({ "tnum": 1 })
    height: 310
    verticalAlignment: Text.AlignVCenter
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
  }

  SystemClock { id: clock; enabled: side.active; precision: SystemClock.Minutes }

  Image {
    id: painting
    anchors.fill: parent
    source: side.wall.conf.picture ? "file://" + side.wall.conf.picture : Qt.resolvedUrl("god.webp")
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    visible: false
    layer.enabled: true
    layer.textureSize: Qt.size(2560, 1440)
  }
  Image {
    id: god
    anchors.fill: parent
    source: Qt.resolvedUrl("god.webp")
    asynchronous: true
    visible: false
    layer.enabled: true
    layer.textureSize: Qt.size(2560, 1440)
  }
  // One light across both screens (blurred once, sampled by Effect)
  Atmosphere {
    id: air
    active: side.active
    art: side.music ? side.music.art : ""
    switchAt: side.music && side.music.artAt > 0 ? side.music.artAt - side.wall.skew : 0 // the main wall's moment, by this clock
    on: side.music !== null
    fromX: 1080 + side.wall.gap; fromY: side.wall.conf.drop
    onSwapped: side.wall.probe("light")
    onLoaded: function(url) { side.wall.sideReady = url }
  }
  Eyes {
    visible: side.wall.strange
    anchors.fill: parent
    world: side.wall.world
    cover: air.source
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    lips: Qt.vector2d(1080 + side.wall.gap + side.width / 2, side.wall.conf.drop + 56 + (side.lineY - 166) / 2)
    shade: side.music ? Qt.vector4d(0.26, 0.36, 1, 1) : Qt.vector4d(0.0, 0.10, 1, 1)
    stops: Qt.vector4d(0.46, 0.80, side.wall.world.dim, air.fade)
  }
  Backdrop {
    visible: side.wall.pour && air.fade > 0
    anchors.fill: parent
    world: side.wall.world; cover: air.source; fade: air.fade
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
  }
  Ribbons {
    visible: side.wall.pour
    anchors.fill: parent
    world: side.wall.world
    cover: air.source; tint: air.fade
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    level: true
    sung: side.duet && side.music !== null && side.music.lyrics === "synced" && side.music.lines.length > 0
  }
  Stage {
    visible: side.wall.staged || warming !== ""
    anchors.fill: parent
    world: side.wall.world
    look: side.wall.look
    cover: air.source; tint: air.fade
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    level: true
    sung: side.duet && side.music !== null && side.music.lyrics === "synced" && side.music.lines.length > 0
    words: saidMap; board: Qt.vector4d(1080 + side.wall.gap + said.x, side.wall.conf.drop + said.y, said.width, said.height)
  }
  Effect {
    visible: side.wall.calm
    anchors.fill: parent
    world: side.wall.world
    picture: painting
    together: god
    cover: air.source
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    halo: Qt.vector4d(1080 + side.wall.gap + 1490, side.wall.conf.drop + 190, 178, side.wall.conf.picture && painting.status === Image.Ready ? 1 : 0)
    drips: side.wall.conf.picture ? Qt.vector4d(1500, 92, 190, 1000) : Qt.vector4d(0, 1, 0, 1)
    // The main wall's shading, continued at the same heights
    shade: side.music ? Qt.vector4d(0.33, 0.36, 0.74, 0.82) : Qt.vector4d(0.13, 0.15, 0.80, 0.87)
    stops: Qt.vector4d(0.23, 0.70, side.wall.world.dim, air.fade)
  }
  Dust {
    visible: side.wall.calm
    anchors.fill: parent
    world: side.wall.world
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
  }

  Item {
  anchors.fill: parent
  opacity: 1 - side.wall.world.dim

  // The time stands whole on the main wall; here only when on its own
  Eerie {
    visible: side.wall.strange && !side.joined && !side.duet
    x: side.margin; y: side.lineY - 416; width: 912; height: 310
    wall: side.wall
    text: Qt.formatTime(clock.date, "HH:mm")
    off: Qt.vector2d(1080 + side.wall.gap + x, side.wall.conf.drop + y)
    home: Qt.vector2d(1080 + side.wall.gap + 1080, side.wall.conf.drop + 440)
  }
  Row {
    visible: !side.wall.strange
    x: side.margin - (side.wall.tallLayout ? 9 : 21); y: side.lineY - (side.wall.tallLayout ? 180 : 416)
    scale: side.wall.tallLayout ? 0.4 : 1; transformOrigin: Item.TopLeft
    spacing: 35
    opacity: side.joined || side.duet ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
    Digits { text: Qt.formatTime(clock.date, "HH"); font.weight: Font.Bold }
    Digits { text: Qt.formatTime(clock.date, "mm"); font.weight: Font.Thin }
  }

  ShaderEffectSource { // on the water wall the words are light in the sky, and on the lake
    id: saidMap
    width: 1; height: 1; visible: false
    readonly property bool used: side.wall.look === "mercury"
    sourceItem: used ? said : null
    hideSource: used; live: used && side.duet; mipmap: true; smooth: true
    textureSize: Qt.size(Math.round(said.width), said.height)
  }
  Song {
    id: said
    x: side.margin; width: side.width - 2 * side.margin
    y: side.wall.look === "mercury" ? 12 : side.wall.tallLayout ? 168 : 56
    height: side.wall.look === "mercury" ? 256 : side.wall.tallLayout ? 404 : side.lineY - 110 - y
    wall: side.wall; music: side.music; position: side.position
    shown: side.duet
  }

  // Level with the main wall's date and weather — cleanly above the reactive LinkLine
  Item {
    x: side.margin; width: side.width - 2 * side.margin
    y: side.lineY - 96 - side.rise + (side.wall.pour && side.duet ? 26 : 0); height: 53
    JobText { // a build, a test or a render on either machine; JobLine fills the line below it
      id: work
      wall: side.wall; active: side.active
      anchors.verticalCenter: parent.verticalCenter
      x: side.wall.tallLayout && !side.joined && !side.duet ? 420 : 0
      most: parent.width - x - told.width - 60
    }
    Label {
      visible: !side.duet && !work.shown
      anchors.verticalCenter: parent.verticalCenter
      x: side.wall.tallLayout && !side.joined ? 420 : 0 // beside the time
      text: side.joined ? side.wall.conf.name : clock.date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM")
      font.pixelSize: 44; font.weight: Font.Medium
    }
    Row {
      id: told
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: 16
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: side.duet ? "\u{F075A}" : side.wall.bonded ? "\u{F0337}" : "\u{F0338}"
        font.family: Style.font.family; font.pixelSize: 34
        color: side.wall.bonded ? side.wall.accent : side.wall.ink
        opacity: side.wall.bonded ? 1 : 0.6
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 900)
        font.features: ({ "tnum": 1 })
        text: side.duet && side.music ? side.duration(side.second * 1000) + " / " + side.duration(side.music.length)
          : side.wall.t(side.wall.bonded ? "linked" : "away").arg(side.wall.conf.peerName)
        font.pixelSize: 34; font.weight: Font.Medium
        opacity: side.wall.bonded ? 1 : 0.6
      }
      Label {
        visible: side.wall.bonded && !side.duet
        anchors.verticalCenter: parent.verticalCenter
        text: side.wall.t("delay").arg(Commons.I18n.formatNumber(side.link.ms))
        font.pixelSize: 34; font.features: ({ "tnum": 1 }); opacity: 0.55
      }
    }
  }

  LinkLine {
    y: side.lineY; width: side.width
    from: 1080 + side.wall.gap; total: from + nodeX
    nodeX: side.width - side.margin; nodeFirst: false
    linked: side.wall.bonded
    progress: side.duet && side.music && side.music.length > 0 ? side.position / side.music.length : -1
    ink: side.wall.ink; accent: side.wall.accent; world: side.wall.world
    cover: air.source; tint: air.fade
  }

  JobLine {
    y: side.lineY - 1; width: side.width
    wall: side.wall
    start: side.wall.bonded ? 93 : side.margin
    from: side.wall.bonded ? 1080 + side.wall.gap : 0; total: from + side.width - side.margin
    visible: opacity > 0.01 && !side.wall.pour && !side.duet
  }

  // This machine's chats — cleanly below the reactive LinkLine with zero overlap
  Row {
    id: chatRow
    x: side.margin; y: side.lineY + (side.wall.staged ? 54 : 40) - side.rise
    width: side.width - 2 * side.margin
    spacing: 96
    Repeater {
      model: ScriptModel { values: side.wall.rows(side.chats) }
      Chat {
        required property string modelData
        required property int index
        extra: side.more > 0 && index === side.chats.length - 1 ? side.wall.tn("more", side.more) : ""
        width: side.chats.length > 1 ? (chatRow.width - chatRow.spacing) / 2 : chatRow.width
        wall: side.wall; now: clock.date
        about: JSON.parse(modelData)[1]
        big: 44; before: 1
      }
    }
    Column {
      visible: side.chats.length === 0
      spacing: 10
      Label { text: side.wall.t("ready"); font.pixelSize: 48; font.weight: Font.DemiBold; font.letterSpacing: -1 }
      Label { visible: side.feed.agents.last !== ""; width: chatRow.width; text: side.wall.t("lastDone").arg(side.feed.agents.last); opacity: 0.62 }
    }
  }

  // This machine
  Rectangle {
    x: side.margin; width: side.width - 2 * side.margin; height: 2
    y: metrics.y - 24
    color: Util.alpha(side.wall.ink, 0.22)
  }
  Row {
    id: metrics
    x: side.margin; width: side.width - 2 * side.margin
    anchors { bottom: parent.bottom; bottomMargin: 44 }
    readonly property var m: side.feed.machine || {}
    readonly property var fans: m.fans || []
    // A disk takes the room of one and a half readings
    readonly property var disks: m.disks || []
    readonly property real cell: width / (items.length + 1.5 * disks.length)
    function num(value, unit, decimals) {
      return value === undefined || value === null ? "—" : Commons.I18n.formatNumber(value, decimals || 0) + unit
    }
    readonly property var items: [
      { icon: "\u{F0EE0}", label: "cpu", value: metrics.num(metrics.m.cpu, "%"), heat: metrics.m.temp, alert: metrics.m.cpu >= 85 }
    ].concat((m.gpus || []).map(function(g) {
      return { icon: "\u{F08AE}", label: g.kind, value: metrics.num(g.busy, "%"), heat: g.temp, alert: g.busy >= 90 }
    }), [
      { icon: "\u{F0210}", label: metrics.fans.length > 1 ? "cpuFan" : "fan", value: metrics.num(metrics.fans[0], " rpm"), alert: false },
      { icon: "\u{F0210}", label: "gpuFan", value: metrics.num(metrics.fans[1], " rpm"), alert: false },
      { icon: "\u{F035B}", label: "memory", value: metrics.num(metrics.m.free, " GB", 1), alert: metrics.m.free < 1 },
      { icon: "\u{F0079}", label: "battery", value: metrics.num(metrics.m.battery, "%"), alert: metrics.m.battery !== null && metrics.m.battery <= 15 },
      { icon: "\u{F0150}", label: "uptime", value: metrics.m.uptime || "—", alert: false }
    ])
    Repeater {
      model: ScriptModel { values: side.wall.rows(metrics.items) }
      Column {
        required property string modelData
        readonly property var reading: JSON.parse(modelData)[1]
        width: metrics.cell
        spacing: 8
        Row {
          spacing: 10
          Label { anchors.verticalCenter: parent.verticalCenter; text: reading.icon; font.family: Style.font.family; font.pixelSize: 24; color: reading.alert ? side.wall.alert : side.wall.accent }
          Label { anchors.verticalCenter: parent.verticalCenter; text: side.wall.t(reading.label); font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78 }
        }
        Row {
          spacing: 10
          Label {
            text: reading.value
            color: reading.alert ? side.wall.alert : side.wall.brightInk
            font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
          }
          Label {
            visible: typeof reading.heat === "number"
            text: metrics.num(reading.heat, "°C")
            color: reading.heat >= 95 ? side.wall.alert : side.wall.ink
            opacity: reading.heat >= 95 ? 1 : 0.7
            font.pixelSize: 29; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
          }
        }
      }
    }
    DiskRow { wall: side.wall; disks: metrics.disks; gap: 48; width: metrics.cell * 1.5 * metrics.disks.length }
  }
  }
}

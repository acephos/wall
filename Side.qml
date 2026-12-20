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
    position = !music ? 0 : music.playing ? Math.max(0, Date.now() - music.began) : music.at
    wall.sidePosition = music && music.length > 0 ? position / music.length : 0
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
    source: Qt.resolvedUrl("facing.webp")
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
    art: side.music ? side.music.art : ""
    on: side.music !== null
    fromX: 1080 + side.wall.gap; fromY: side.wall.conf.drop
  }
  Eyes {
    visible: side.wall.strange
    anchors.fill: parent
    world: side.wall.world
    cover: air.source
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    shade: side.music ? Qt.vector4d(0.42, 0.50, 1, 1) : Qt.vector4d(0.0, 0.10, 1, 1)
    stops: Qt.vector4d(0.46, 0.80, side.wall.world.dim, air.fade)
  }
  Effect {
    visible: !side.wall.strange
    anchors.fill: parent
    world: side.wall.world
    picture: painting
    together: god
    cover: air.source
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    halo: Qt.vector4d(1080 + side.wall.gap + 1490, side.wall.conf.drop + 190, 178, painting.status === Image.Ready ? 1 : 0)
    drips: Qt.vector4d(1500, 92, 190, 1000)
    // The main wall's shading, continued at the same heights
    shade: side.music ? Qt.vector4d(0.33, 0.36, 0.74, 0.82) : Qt.vector4d(0.13, 0.15, 0.80, 0.87)
    stops: Qt.vector4d(0.23, 0.70, side.wall.world.dim, air.fade)
  }
  Dust {
    visible: !side.wall.strange
    anchors.fill: parent
    world: side.wall.world
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
  }

  Item {
  anchors.fill: parent
  opacity: 1 - side.wall.world.dim

  // The time stands whole on the main wall; here only when on its own
  Row {
    visible: side.wall.strange && !side.joined && !side.duet
    x: side.margin; y: side.lineY - 416
    spacing: 8
    Repeater {
      model: 4
      Misfit {
        required property int index
        wall: side.wall; width: 222; height: 310
        text: Qt.formatTime(clock.date, "HHmm")[index]
        deal: Math.floor(clock.date.getTime() / 60000) * 4 + index
      }
    }
  }
  Row {
    visible: !side.wall.strange
    x: side.margin - 21; y: side.lineY - 416
    spacing: 35
    opacity: side.joined || side.duet ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
    Digits { text: Qt.formatTime(clock.date, "HH"); font.weight: Font.Bold }
    Digits { text: Qt.formatTime(clock.date, "mm"); font.weight: Font.Thin }
  }

  Song {
    x: side.margin; width: side.width - 2 * side.margin
    y: 56; height: side.lineY - 110 - y
    wall: side.wall; music: side.music; position: side.position
    shown: side.duet
  }

  // Level with the main wall's date and weather
  Item {
    x: side.margin; width: side.width - 2 * side.margin
    y: side.lineY - 86; height: 53
    Label {
      visible: !side.duet
      anchors.verticalCenter: parent.verticalCenter
      text: side.joined ? side.wall.conf.name : clock.date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM")
      font.pixelSize: 44; font.weight: Font.Medium
    }
    Row {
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
        text: side.duet ? side.duration(side.second * 1000) + " / " + side.duration(side.music.length)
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
    progress: side.duet && side.music.length > 0 ? side.position / side.music.length : -1
    ink: side.wall.ink; accent: side.wall.accent; world: side.wall.world
  }

  // This machine's chats
  Row {
    id: chatRow
    x: side.margin; y: side.lineY + 40
    width: side.width - 2 * side.margin
    spacing: 60
    Repeater {
      model: ScriptModel { values: side.wall.rows(side.chats) }
      Column {
        id: chat
        required property int index
        required property string modelData
        readonly property var about: JSON.parse(modelData)[1]
        readonly property int minutes: Math.max(0, Math.floor((clock.date - new Date(about.started)) / 60000))
        readonly property color tone: about.waiting ? Commons.Color.urgent : side.wall.accent
        width: side.chats.length > 1 ? (chatRow.width - chatRow.spacing) / 2 : chatRow.width
        spacing: 8
        Row {
          spacing: 18
          Rectangle { width: 18; height: 18; radius: 9; color: chat.tone; anchors.verticalCenter: parent.verticalCenter }
          Label { text: side.wall.t(chat.about.waiting ? "waiting" : "working").arg(chat.about.title); color: chat.tone; font.weight: Font.DemiBold }
          Label { text: side.wall.elapsed(chat.minutes); opacity: 0.6 }
          Label {
            visible: side.more > 0 && chat.index === side.chats.length - 1
            text: side.wall.tn("more", side.more); opacity: 0.6
          }
        }
        Label { width: parent.width; text: chat.about.steps[0] || side.wall.t("starting"); font.pixelSize: 44; font.weight: Font.DemiBold; font.letterSpacing: -1 }
        Label { width: parent.width; text: chat.about.steps[1] || ""; opacity: 0.6 }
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
    function num(value, unit, decimals) {
      return value === undefined || value === null ? "—" : Commons.I18n.formatNumber(value, decimals || 0) + unit
    }
    readonly property var items: [
      { icon: "\u{F0EE0}", label: "cpu", value: metrics.num(metrics.m.cpu, "%"), heat: metrics.m.temp, alert: metrics.m.cpu >= 85 },
      { icon: "\u{F08AE}", label: "gpu", value: metrics.num(metrics.m.gpu, "%"), heat: metrics.m.gpu_temp, alert: metrics.m.gpu >= 90 },
      { icon: "\u{F0210}", label: metrics.fans.length > 1 ? "cpuFan" : "fan", value: metrics.num(metrics.fans[0], " rpm"), alert: false },
      { icon: "\u{F0210}", label: "gpuFan", value: metrics.num(metrics.fans[1], " rpm"), alert: false },
      { icon: "\u{F035B}", label: "memory", value: metrics.num(metrics.m.free, " GB", 1), alert: metrics.m.free < 1 },
      { icon: "\u{F0A35}", label: "diskUsed", value: metrics.num(metrics.m.disk_used, "%"), alert: metrics.m.disk_used >= 90 },
      { icon: "\u{F02CA}", label: "disk", value: metrics.num(metrics.m.disk_free, " GB"), alert: metrics.m.disk_free < 10 },
      { icon: "\u{F0079}", label: "battery", value: metrics.num(metrics.m.battery, "%"), alert: metrics.m.battery !== null && metrics.m.battery <= 15 },
      { icon: "\u{F0150}", label: "uptime", value: metrics.m.uptime || "—", alert: false }
    ]
    Repeater {
      model: ScriptModel { values: side.wall.rows(metrics.items) }
      Column {
        required property string modelData
        readonly property var reading: JSON.parse(modelData)[1]
        width: metrics.width / 9
        spacing: 8
        Row {
          spacing: 10
          Label { anchors.verticalCenter: parent.verticalCenter; text: reading.icon; font.family: Style.font.family; font.pixelSize: 24; color: reading.alert ? Commons.Color.urgent : side.wall.accent }
          Label { anchors.verticalCenter: parent.verticalCenter; text: side.wall.t(reading.label); font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78 }
        }
        Row {
          spacing: 10
          Label {
            text: reading.value
            color: reading.alert ? Commons.Color.urgent : side.wall.brightInk
            font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
          }
          Label {
            visible: typeof reading.heat === "number"
            text: metrics.num(reading.heat, "°C")
            color: reading.heat >= 95 ? Commons.Color.urgent : side.wall.ink
            opacity: reading.heat >= 95 ? 1 : 0.7
            font.pixelSize: 29; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
          }
        }
      }
    }
  }
  }
}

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
  // While the main wall shows the time, this one carries on with the seconds.
  readonly property bool joined: link.linked && link.shown && !music
  // And while it plays a song, this one is the stage.
  readonly property bool duet: link.shown && music !== null
  property int position: 0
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

  SystemClock { id: clock; enabled: side.active; precision: side.joined ? SystemClock.Seconds : SystemClock.Minutes }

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
  Effect {
    anchors.fill: parent
    visible: painting.status === Image.Ready
    world: side.wall.world
    picture: painting
    together: god
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    drips: Qt.vector4d(1500, 92, 190, 1000)
    fragmentShader: Qt.resolvedUrl("shaders/paint.frag.qsb")
    // Nothing to paint under a song's light
    opacity: side.music && air.opacity === 1 ? 0 : 1
  }
  // One light across both screens
  Atmosphere {
    id: air
    anchors.fill: parent
    art: side.music ? side.music.art : ""
    on: side.music !== null
    fromX: 1080 + side.wall.gap; fromY: side.wall.conf.drop
  }
  Effect {
    anchors.fill: parent
    world: side.wall.world
    off: Qt.vector2d(1080 + side.wall.gap, side.wall.conf.drop)
    halo: Qt.vector4d(1080 + side.wall.gap + 1490, side.wall.conf.drop + 190, 178, 0)
    // The main wall's shading, continued at the same heights
    shade: side.music ? Qt.vector4d(0.33, 0.36, 0.74, 0.82) : Qt.vector4d(0.13, 0.15, 0.80, 0.87)
    stops: Qt.vector4d(0.23, 0.70, side.wall.world.dim, 0)
    fragmentShader: Qt.resolvedUrl("shaders/light.frag.qsb")
  }

  Item {
  anchors.fill: parent
  opacity: 1 - side.wall.world.dim

  // Time: "ss" beside the main wall's "HH mm", or all of it when on its own
  Digits {
    x: side.margin - 21; y: side.lineY - 416
    text: Qt.formatTime(clock.date, "ss")
    font.weight: Font.Thin
    opacity: side.joined ? 0.62 : 0
  }
  Row {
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
    Row {
      visible: side.duet
      anchors.verticalCenter: parent.verticalCenter
      spacing: 22
      Label {
        visible: side.music !== null && side.music.lines.length > 0
        width: Math.min(implicitWidth, 1000)
        text: side.music ? side.music.title : ""
        color: side.wall.brightInk; font.pixelSize: 44; font.weight: Font.DemiBold
      }
      Label { width: Math.min(implicitWidth, 600); text: side.music ? side.music.artist : ""; font.pixelSize: 44; font.weight: Font.Medium; opacity: 0.7 }
    }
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
        text: side.music ? "\u{F075A}" : side.wall.bonded ? "\u{F0337}" : "\u{F0338}"
        font.family: Style.font.family; font.pixelSize: 34
        color: side.wall.bonded ? side.wall.accent : side.wall.ink
        opacity: side.wall.bonded ? 1 : 0.6
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 900)
        font.features: ({ "tnum": 1 })
        text: side.duet ? side.duration(side.position) + " / " + side.duration(side.music.length)
          : side.music ? side.wall.t("nowPlaying").arg(side.music.title).arg(side.music.artist)
          : side.wall.t(side.wall.bonded ? "linked" : "away").arg(side.wall.conf.peerName)
        font.pixelSize: 34; font.weight: Font.Medium
        opacity: side.wall.bonded ? 1 : 0.6
      }
      Label {
        visible: side.wall.bonded && !side.music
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
      model: side.chats
      Column {
        id: chat
        required property var modelData
        required property int index
        readonly property int minutes: Math.max(0, Math.floor((clock.date - new Date(modelData.started)) / 60000))
        readonly property color tone: modelData.waiting ? Commons.Color.urgent : side.wall.accent
        width: side.chats.length > 1 ? (chatRow.width - chatRow.spacing) / 2 : chatRow.width
        spacing: 8
        Row {
          spacing: 18
          Rectangle { width: 18; height: 18; radius: 9; color: chat.tone; anchors.verticalCenter: parent.verticalCenter }
          Label { text: side.wall.t(chat.modelData.waiting ? "waiting" : "working").arg(chat.modelData.title); color: chat.tone; font.weight: Font.DemiBold }
          Label { text: side.wall.elapsed(chat.minutes); opacity: 0.6 }
          Label {
            visible: side.more > 0 && chat.index === side.chats.length - 1
            text: side.wall.tn("more", side.more); opacity: 0.6
          }
        }
        Label { width: parent.width; text: chat.modelData.steps[0] || side.wall.t("starting"); font.pixelSize: 44; font.weight: Font.DemiBold; font.letterSpacing: -1 }
        Label { width: parent.width; text: chat.modelData.steps[1] || ""; opacity: 0.6 }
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
    Repeater {
      model: [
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
      Column {
        required property var modelData
        width: metrics.width / 9
        spacing: 8
        Row {
          spacing: 10
          Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Style.font.family; font.pixelSize: 24; color: modelData.alert ? Commons.Color.urgent : side.wall.accent }
          Label { anchors.verticalCenter: parent.verticalCenter; text: side.wall.t(modelData.label); font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78 }
        }
        Row {
          spacing: 10
          Label {
            text: modelData.value
            color: modelData.alert ? Commons.Color.urgent : side.wall.brightInk
            font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
          }
          Label {
            visible: typeof modelData.heat === "number"
            text: metrics.num(modelData.heat, "°C")
            color: modelData.heat >= 95 ? Commons.Color.urgent : side.wall.ink
            opacity: modelData.heat >= 95 ? 1 : 0.7
            font.pixelSize: 29; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
          }
        }
      }
    }
  }
  }
}

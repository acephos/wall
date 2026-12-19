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
    anchors.fill: parent
    source: Qt.resolvedUrl("facing.webp")
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }
  // The cover of what plays on the other machine lights both screens.
  Item {
    anchors.fill: parent
    opacity: side.music && cover.status === Image.Ready ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
    Image {
      id: cover
      anchors.fill: parent
      source: side.music ? side.music.art : ""
      sourceSize: Qt.size(320, 320)
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      visible: false
    }
    MultiEffect { anchors.fill: cover; source: cover; blurEnabled: true; blurMax: 64; blur: 1; saturation: 0.15 }
    Rectangle { anchors.fill: parent; color: side.wall.paper; opacity: 0.66 }
  }
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0.0; color: Util.alpha(side.wall.paper, 0.12) }
      GradientStop { position: 0.20; color: Util.alpha(side.wall.paper, 0.15) }
      GradientStop { position: 0.66; color: Util.alpha(side.wall.paper, 0.80) }
      GradientStop { position: 1.0; color: Util.alpha(side.wall.paper, 0.90) }
    }
  }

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
    opacity: side.joined ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
    Digits { text: Qt.formatTime(clock.date, "HH"); font.weight: Font.Bold }
    Digits { text: Qt.formatTime(clock.date, "mm"); font.weight: Font.Thin }
  }

  // Level with the main wall's date and weather
  Item {
    x: side.margin; width: side.width - 2 * side.margin
    y: side.lineY - 86; height: 53
    Label {
      anchors.verticalCenter: parent.verticalCenter
      text: side.joined ? side.wall.conf.name : clock.date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM")
      font.pixelSize: 44; font.weight: Font.Medium
    }
    Row {
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: 16
      Label {
        anchors.verticalCenter: parent.verticalCenter
        text: side.music ? "\u{F075A}" : side.link.linked ? "\u{F0337}" : "\u{F0338}"
        font.family: Style.font.family; font.pixelSize: 34
        color: side.link.linked ? side.wall.accent : side.wall.ink
        opacity: side.link.linked ? 1 : 0.6
      }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 900)
        text: side.music ? side.wall.t("nowPlaying").arg(side.music.title).arg(side.music.artist)
          : side.wall.t(side.link.linked ? "linked" : "away").arg(side.wall.conf.peerName)
        font.pixelSize: 34; font.weight: Font.Medium
        opacity: side.link.linked ? 1 : 0.6
      }
      Label {
        visible: side.link.linked && !side.music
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
    linked: side.link.linked; running: side.active
    ink: side.wall.ink; accent: side.wall.accent
  }

  // This machine's chats
  Row {
    id: chatRow
    x: side.margin; y: side.lineY + 50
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
    y: metrics.y - 30
    color: Util.alpha(side.wall.ink, 0.22)
  }
  Row {
    id: metrics
    x: side.margin; width: side.width - 2 * side.margin
    anchors { bottom: parent.bottom; bottomMargin: 60 }
    readonly property var m: side.feed.machine || {}
    function num(value, unit, decimals) {
      return value === undefined || value === null ? "—" : Commons.I18n.formatNumber(value, decimals || 0) + unit
    }
    Repeater {
      model: [
        { icon: "\u{F0EE0}", label: "cpu", value: metrics.num(metrics.m.cpu, "%"), alert: metrics.m.cpu >= 85 },
        { icon: "\u{F050F}", label: "temperature", value: metrics.num(metrics.m.temp, "°C"), alert: metrics.m.temp >= 92 },
        { icon: "\u{F0210}", label: "fan", value: metrics.num(metrics.m.fan, " rpm"), alert: false },
        { icon: "\u{F035B}", label: "memory", value: metrics.num(metrics.m.free, " GB", 1), alert: metrics.m.free < 1 },
        { icon: "\u{F02CA}", label: "disk", value: metrics.num(metrics.m.disk_free, " GB"), alert: metrics.m.disk_free < 10 },
        { icon: "\u{F0079}", label: "battery", value: metrics.num(metrics.m.battery, "%"), alert: metrics.m.battery <= 15 },
        { icon: "\u{F0150}", label: "uptime", value: metrics.m.uptime || "—", alert: false }
      ]
      Column {
        required property var modelData
        width: metrics.width / 7
        spacing: 8
        Row {
          spacing: 10
          Label { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Style.font.family; font.pixelSize: 24; color: modelData.alert ? Commons.Color.urgent : side.wall.accent }
          Label { anchors.verticalCenter: parent.verticalCenter; text: side.wall.t(modelData.label); font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78 }
        }
        Label {
          width: parent.width - 16
          text: modelData.value
          color: modelData.alert ? Commons.Color.urgent : side.wall.brightInk
          font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
        }
      }
    }
  }
}

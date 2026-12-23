import QtQuick
import qs.Commons
import qs.Commons as Commons

// The portrait wall's clock & track overlay beside the vertical visual shaft.
// On most tall layouts (ribbons, clockwork, prism, tectonic, synapse) the column
// stands on the left (x: 84); on `mercury` (the mountain and its waterfall on
// the left) it stands on the right (x: 604).
Item {
  id: tower
  property var wall: null
  property date now: new Date()
  property bool playing: false
  property bool solo: false // with the words of the song here too, below the turn
  property int position: 0
  property string title: ""
  property string artist: ""
  readonly property real column: 392
  readonly property bool onRight: wall !== null && wall.look === "mercury"
  readonly property real colX: onRight ? 604 : 84
  // The words show here only while the other wall is away. While it is there they are not
  // built at all: laying out a whole song's words costs this machine ~100 ms at every change.
  readonly property bool alone: wall !== null && wall.tallLayout && !(wall.link.linked && wall.link.shown)

  // The tower and the lake's large clock digits are drawn once, too faint to see, soon after the
  // wall starts (with the looks in Stage.qml), so the first switch doesn't stop to make them.
  property bool warming: false
  Timer { interval: 26700; running: true; onTriggered: { tower.warming = !tower.warming; if (tower.warming) { interval = 300; restart() } } }
  Row {
    visible: tower.warming && !tower.onRight
    opacity: tower.wall !== null && tower.wall.tallLayout ? 0.002 : 1 // the whole tower is faint otherwise
    Repeater {
      model: 1
      Time { text: "0123456789:" }
    }
  }

  component Line: Text {
    textFormat: Text.PlainText
    color: tower.wall.ink
    font.family: tower.wall.face
    font.pixelSize: 36
    font.weight: Font.Medium
    elide: Text.ElideRight
    maximumLineCount: 1
  }
  component Time: Text { // the time, in the face that goes with the picture
    textFormat: Text.PlainText
    color: tower.wall.brightInk
    font.family: tower.wall.clockFace; font.weight: tower.wall.clockWeight; font.features: tower.wall.classic ? ({}) : ({ "tnum": 1 })
    property real size: 160
    font.pixelSize: size
    font.letterSpacing: -size * (tower.wall.classic ? 0.02 : 0.035)
    verticalAlignment: Text.AlignVCenter
  }
  component Pair: Time {
    renderType: Text.CurveRendering
    size: tower.wall.classic ? 360 : 326
    width: tower.column
    height: 268
    horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft
  }
  component Face: Item {
    property bool shown: false
    anchors.fill: parent
    opacity: shown || (tower.warming && !tower.wall.tallLayout) ? 1 : 0 // the whole tower is unseen while it warms
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
  }

  Face {
    shown: !tower.wall.musicActive
    Pair { x: tower.colX + (tower.onRight ? 0 : tower.wall.classic ? -8 : -14); y: 58; text: Qt.formatTime(tower.now, "HH") }
    Pair { x: tower.colX + (tower.onRight ? 0 : tower.wall.classic ? -8 : -14); y: 342; text: Qt.formatTime(tower.now, "mm") }
    Column {
      x: tower.colX; y: 640; width: tower.column
      spacing: 4
      Line { width: parent.width; horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft; text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd"); color: tower.wall.brightInk }
      Line { width: parent.width; horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft; text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "d MMMM"); opacity: 0.72 }
      Row {
        anchors.right: tower.onRight ? parent.right : undefined
        visible: !!tower.wall.feed.weather.temp
        topPadding: 18
        spacing: 14
        Line { text: tower.wall.feed.weather.icon || ""; font.family: Style.font.family; color: tower.wall.accent }
        Line { text: tower.wall.feed.weather.temp || "" }
      }
    }
  }

  Face {
    shown: tower.playing
    Column {
      x: tower.colX; y: 496; width: tower.column
      spacing: 8
      Line {
        width: parent.width
        horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft
        text: tower.title
        color: tower.wall.brightInk
        font.pixelSize: 38; font.weight: Font.DemiBold; font.letterSpacing: -0.4
        lineHeight: 1.0
        wrapMode: Text.Wrap; maximumLineCount: tower.onRight ? 2 : 3
      }
      Line {
        width: parent.width
        horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft
        text: tower.artist; font.pixelSize: 25; opacity: 0.74
        wrapMode: Text.Wrap; maximumLineCount: tower.onRight ? 1 : 2
      }
      // Compact clock flows naturally inside this Column on Mercury -> guaranteed ZERO overlap!
      Column {
        visible: tower.onRight && !tower.solo
        width: parent.width
        topPadding: 30
        spacing: 6
        Time { anchors.right: parent.right; text: Qt.formatTime(tower.now, "HH:mm"); size: 172; height: 136 }
        Row {
          anchors.right: parent.right
          spacing: 14
          Line { text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd, d MMM") }
          Line { visible: !!tower.wall.feed.weather.temp; text: tower.wall.feed.weather.temp || "" }
        }
      }
    }
    // Standard full-width lower clock row for left-column tall walls
    Item {
      visible: !tower.onRight
      x: 84; y: 972; width: tower.width - 168; height: 110
      opacity: tower.solo ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
      Time { x: -5; anchors.bottom: parent.bottom; text: Qt.formatTime(tower.now, "HH:mm"); size: tower.wall.classic ? 156 : 132; height: 110 }
      Column {
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
        spacing: 4
        Line { anchors.right: parent.right; text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM") }
        Row {
          anchors.right: parent.right
          visible: !!tower.wall.feed.weather.temp
          spacing: 12
          Line { text: tower.wall.feed.weather.icon || ""; font.family: Style.font.family; color: tower.wall.accent }
          Line { text: tower.wall.feed.weather.temp || "" }
        }
      }
    }
    Row { // the time, small, in the hollow of the turn
      x: 84; y: 792; spacing: 20
      opacity: tower.solo ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
      Time { id: small; text: Qt.formatTime(tower.now, "HH:mm"); size: tower.wall.classic ? 84 : 72 }
      Line { visible: text !== ""; anchors.baseline: small.baseline; text: tower.wall.feed.weather.temp || ""; opacity: 0.74 }
    }
    Song {
      x: 84; y: 896; width: tower.width - 168; height: 432
      wall: tower.wall
      shown: tower.solo
      holds: tower.alone
      music: tower.playing && tower.alone ? ({ lines: tower.wall.lyricsLines, lyrics: tower.wall.lyricsStatus, length: tower.wall.trackLengthMs }) : null
      position: tower.position
      centered: false; size: 72
    }
  }
}

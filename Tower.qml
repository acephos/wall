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
      model: [Font.Bold, Font.Thin]
      Line { required property int modelData; text: "0123456789:"; font.pixelSize: 150; font.weight: modelData; font.letterSpacing: -6; font.features: ({ "tnum": 1 }); maximumLineCount: 1; elide: Text.ElideNone }
    }
  }

  component Line: Text {
    textFormat: Text.PlainText
    color: tower.wall.ink
    font.family: tower.wall.face
    font.pixelSize: 40
    font.weight: Font.Medium
    elide: Text.ElideRight
    maximumLineCount: 1
  }
  component Pair: Text {
    textFormat: Text.PlainText
    renderType: Text.CurveRendering
    color: tower.wall.brightInk
    font.family: tower.wall.face
    font.pixelSize: 318
    font.letterSpacing: -13
    font.features: ({ "tnum": 1 })
    height: 268
    verticalAlignment: Text.AlignVCenter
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
    Pair { x: tower.onRight ? 604 : 67; width: tower.column; horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft; y: 62; text: Qt.formatTime(tower.now, "HH"); font.weight: Font.Bold }
    Pair { x: tower.onRight ? 604 : 67; width: tower.column; horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft; y: 330; text: Qt.formatTime(tower.now, "mm"); font.weight: Font.Thin }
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
        font.pixelSize: tower.onRight ? 40 : 44; font.weight: Font.Bold; font.letterSpacing: -0.8
        lineHeight: 1.04
        wrapMode: Text.Wrap; maximumLineCount: tower.onRight ? 2 : 3
      }
      Line {
        width: parent.width
        horizontalAlignment: tower.onRight ? Text.AlignRight : Text.AlignLeft
        text: tower.artist; font.pixelSize: tower.onRight ? 28 : 30; opacity: 0.76
        wrapMode: Text.Wrap; maximumLineCount: tower.onRight ? 1 : 2
      }
      // Compact clock flows naturally inside this Column on Mercury -> guaranteed ZERO overlap!
      Column {
        visible: tower.onRight && !tower.solo
        width: parent.width
        topPadding: 30
        spacing: 6
        Row { // the time, large, its right edge on the cover's
          anchors.right: parent.right
          anchors.rightMargin: -4 // the digits' own side bearing
          spacing: 14
          Line { text: Qt.formatTime(tower.now, "HH"); color: tower.wall.brightInk; font.pixelSize: 150; font.weight: Font.Bold; font.letterSpacing: -6; font.features: ({ "tnum": 1 }); height: 124; verticalAlignment: Text.AlignVCenter }
          Line { text: Qt.formatTime(tower.now, "mm"); color: tower.wall.brightInk; font.pixelSize: 150; font.weight: Font.Thin; font.letterSpacing: -6; font.features: ({ "tnum": 1 }); height: 124; verticalAlignment: Text.AlignVCenter }
        }
        Row {
          anchors.right: parent.right
          spacing: 14
          Line { text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd, d MMM"); font.pixelSize: 30; opacity: 0.74 }
          Line { visible: !!tower.wall.feed.weather.temp; text: tower.wall.feed.weather.temp || ""; font.pixelSize: 30; opacity: 0.82 }
        }
      }
    }
    // Standard full-width lower clock row for left-column tall walls
    Item {
      visible: !tower.onRight
      x: 84; y: 972; width: tower.width - 168; height: 110
      opacity: tower.solo ? 0 : 1
      Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
      Row {
        x: -7
        anchors.bottom: parent.bottom
        spacing: 10
        Line { id: hours; text: Qt.formatTime(tower.now, "HH"); color: tower.wall.brightInk; font.pixelSize: 124; font.weight: Font.Bold; font.letterSpacing: -5; font.features: ({ "tnum": 1 }); height: 110; verticalAlignment: Text.AlignVCenter }
        Line { text: Qt.formatTime(tower.now, "mm"); color: tower.wall.brightInk; font.pixelSize: 124; font.weight: Font.Thin; font.letterSpacing: -5; font.features: ({ "tnum": 1 }); height: 110; verticalAlignment: Text.AlignVCenter }
      }
      Column {
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 8 }
        spacing: 4
        Line { anchors.right: parent.right; text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM"); font.pixelSize: 32 }
        Row {
          anchors.right: parent.right
          visible: !!tower.wall.feed.weather.temp
          spacing: 12
          Line { text: tower.wall.feed.weather.icon || ""; font.family: Style.font.family; font.pixelSize: 32; color: tower.wall.accent }
          Line { text: tower.wall.feed.weather.temp || ""; font.pixelSize: 32 }
        }
      }
    }
    Row { // the time, small, in the hollow of the turn
      x: 84; y: 792; spacing: 20
      opacity: tower.solo ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
      Line { id: small; text: Qt.formatTime(tower.now, "HH:mm"); color: tower.wall.brightInk; font.pixelSize: 64; font.weight: Font.DemiBold; font.letterSpacing: -2; font.features: ({ "tnum": 1 }) }
      Line { visible: text !== ""; anchors.baseline: small.baseline; text: tower.wall.feed.weather.temp || ""; font.pixelSize: 34; opacity: 0.72 }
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

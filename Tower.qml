import QtQuick
import qs.Commons
import qs.Commons as Commons

// The portrait wall beside its falling ribbons: in the column left of them the
// time, or the cover of a song. Below the turn everything has the full width.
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
    opacity: shown ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Style.duration(320); easing.type: Easing.OutCubic } }
  }

  Face {
    shown: !tower.wall.musicActive
    Pair { x: 67; y: 62; text: Qt.formatTime(tower.now, "HH"); font.weight: Font.Bold }
    Pair { x: 67; y: 330; text: Qt.formatTime(tower.now, "mm"); font.weight: Font.Thin }
    Column {
      x: 84; y: 640
      spacing: 4
      Line { text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd"); color: tower.wall.brightInk }
      Line { text: tower.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "d MMMM"); opacity: 0.72 }
      Row {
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
      x: 84; y: 522; width: tower.column
      spacing: 10
      Line {
        width: parent.width
        text: tower.title
        color: tower.wall.brightInk
        font.pixelSize: 46; font.weight: Font.Bold; font.letterSpacing: -0.9
        lineHeight: 1.04
        wrapMode: Text.Wrap; maximumLineCount: 3
      }
      Line { width: parent.width; text: tower.artist; font.pixelSize: 31; opacity: 0.74; wrapMode: Text.Wrap; maximumLineCount: 2 }
    }
    Item {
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
      x: 84; y: 924; width: tower.width - 168; height: 450
      wall: tower.wall
      shown: tower.solo
      music: tower.playing ? ({ lines: tower.wall.lyricsLines, lyrics: tower.wall.lyricsStatus, length: tower.wall.trackLengthMs }) : null
      position: tower.position
      centered: false; size: 72
    }
  }
}

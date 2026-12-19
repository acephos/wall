import QtQuick
import qs.Commons

// The side wall's stage while the main wall plays a song: its lyrics, or its
// title when there are none.
Item {
  id: stage
  property var wall: null
  property var music: null
  property int position: 0
  property bool shown: false
  readonly property var lines: music ? music.lines : []
  readonly property bool synced: music !== null && music.lyrics === "synced"
  readonly property bool lyrics: lines.length > 0
  readonly property int current: {
    if (!synced) return -1
    var found = -1
    for (var i = 0; i < lines.length && lines[i].at <= position + 250; i++) found = i
    return found
  }

  opacity: shown ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  Text {
    anchors.fill: parent
    textFormat: Text.PlainText
    renderType: Text.CurveRendering
    text: stage.music ? stage.music.title : ""
    color: stage.wall.brightInk
    font.family: stage.wall.face
    font.weight: Font.Bold
    font.pixelSize: 210
    font.letterSpacing: -6
    fontSizeMode: Text.Fit
    minimumPixelSize: 72
    lineHeight: 0.92
    wrapMode: Text.Wrap
    elide: Text.ElideRight
    verticalAlignment: Text.AlignBottom
    opacity: stage.lyrics ? 0 : 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
  }

  Item {
    id: view
    anchors.fill: parent
    opacity: stage.lyrics ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

    Item {
      anchors.fill: parent
      clip: true

      Column {
        id: column
        width: parent.width
        spacing: stage.synced ? 26 : 18
        readonly property real goal: {
          if (stage.synced) {
            var line = rows.count > 0 ? rows.itemAt(Math.max(0, stage.current)) : null
            return line ? view.height * 0.5 - line.y - line.height / 2 : 0
          }
          // Not timed: move through them evenly over the song.
          var length = stage.music ? stage.music.length : 0
          var spare = Math.max(0, height - view.height * 0.6)
          return view.height * 0.3 - (length > 0 ? spare * Math.min(1, stage.position / length) : 0)
        }
        y: goal
        Behavior on y { NumberAnimation { duration: Style.duration(290); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

        Repeater {
          id: rows
          model: stage.lines
          Column {
            id: row
            required property var modelData
            required property int index
            readonly property bool now: stage.synced && index === stage.current
            width: column.width
            spacing: 4
            transformOrigin: Item.Left
            scale: !stage.synced || now ? 1 : 0.62
            readonly property real seat: y + height / 2 + column.goal
            readonly property real edge: Math.max(0, Math.min(1, seat / 110, (view.height - seat) / 110))
            visible: opacity > 0.01
            opacity: edge * (!stage.synced ? 0.85 : now ? 1 : index === stage.current + 1 ? 0.5 : index < stage.current ? 0.2 : 0.32)
            Behavior on scale { NumberAnimation { duration: Style.duration(290); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
            Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
            Text {
              width: parent.width
              textFormat: Text.PlainText
              renderType: Text.CurveRendering
              text: row.modelData.text
              color: stage.wall.brightInk
              font.family: stage.wall.face
              font.weight: Font.Bold
              font.pixelSize: stage.synced ? 98 : 50
              font.letterSpacing: stage.synced ? -2.5 : -1
              lineHeight: 1.04
              wrapMode: Text.Wrap
            }
            Text {
              width: parent.width
              visible: text !== ""
              textFormat: Text.PlainText
              text: row.modelData.rom
              color: stage.wall.ink
              opacity: 0.7
              font.family: stage.wall.face
              font.pixelSize: stage.synced ? 44 : 28
              wrapMode: Text.Wrap
            }
          }
        }
      }
    }
  }
}

import QtQuick
import qs.Commons

// The side wall's stage while the main wall plays a song: its lyrics. Without
// any, the light and the strings have it to themselves.
Item {
  id: stage
  property var wall: null
  property var music: null
  property int position: 0
  property bool shown: false
  property int size: 98      // of the words
  readonly property real part: size / 98
  // Kept through a pause, so the words are there the moment it plays again instead of being
  // built anew while the song has already started.
  property bool holds: true // false: let them go, nothing here is needed now
  property var kept: null
  onMusicChanged: if (music !== null) kept = music
  onHoldsChanged: if (!holds) kept = null
  readonly property var song: music !== null ? music : holds ? kept : null
  readonly property var lines: song ? song.lines || [] : []
  readonly property bool synced: song !== null && song.lyrics === "synced"
  readonly property bool lyrics: synced && lines.length > 0
  readonly property int current: {
    if (!synced) return -1
    var found = -1, all = lines, target = position + 200 // read once, this runs for every frame
    for (var i = 0; i < all.length && all[i].at <= target; i++) found = i
    return found
  }

  // Sung now: from its first word until it ends
  readonly property bool voiced: shown && current >= 0 && position < till(current) + 350
  function till(index) {
    var line = lines[index], next = lines[index + 1]
    var most = next ? next.at : line.at + 6000
    return line.end > line.at ? Math.min(line.end, most) : Math.min(most, line.at + 900 + line.text.length * 130)
  }
  readonly property bool ethereal: wall !== null && wall.look === "mercury"
  property bool centered: synced && wall !== null && wall.lively // in the great mouth, or between the ribbons
  Binding { target: stage.wall; property: "sungHeight"; value: stage.synced && rows.count > 0 && rows.itemAt(Math.max(0, stage.current)) ? rows.itemAt(Math.max(0, stage.current)).height : 100; when: stage.wall !== null && (stage.wall.side || stage.shown) }
  Binding { target: stage.wall; property: "singing"; value: stage.voiced; when: stage.wall !== null && (stage.wall.side || stage.shown) }
  // Its words, each with the moment it begins. Without those, by their length.
  function wordsOf(index) {
    var line = lines[index], text = line.text, marks = line.words || [], out = []
    var parts = /\s/.test(text) || text.length < 13 ? text.match(/\S+\s*/g) : text.match(/[^]{1,2}/g)
    var span = till(index) - line.at, at = 0
    for (var i = 0; i < parts.length; i++) {
      var begins = line.at + span * 0.92 * at / text.length
      for (var j = 0; j < marks.length && marks[j][1] <= at; j++) begins = marks[j][0]
      out.push({ text: parts[i].trim(), gap: /\s$/.test(parts[i]), at: begins })
      at += parts[i].length
    }
    return out
  }

  opacity: shown ? 1 : 0
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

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
        spacing: stage.centered ? 118 : stage.synced ? Math.round(44 * stage.part) : 18
        readonly property real goal: {
          if (stage.synced) {
            var line = rows.count > 0 ? rows.itemAt(Math.max(0, stage.current)) : null
            return line ? view.height * 0.5 - line.y - line.height / 2 : 0
          }
          // Not timed: move through them evenly over the song.
          var length = stage.song ? stage.song.length : 0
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
            transformOrigin: !stage.centered ? Item.Left : index > stage.current ? Item.Top : index < stage.current ? Item.Bottom : Item.Center
            scale: !stage.synced || now ? 1 : stage.centered ? 0.5 : 0.62
            readonly property real seat: y + height / 2 + column.goal
            readonly property real edge: Math.max(0, Math.min(1, seat / 110, (view.height - seat) / (stage.centered ? 40 : 110)))
            opacity: edge * (!stage.synced ? 0.85 : now ? (stage.ethereal ? 0.86 : 1) : index === stage.current + 1 ? (stage.ethereal ? 0.34 : stage.centered ? 0.85 : 0.5) : index < stage.current ? (stage.ethereal ? 0.14 : 0.2) : (stage.ethereal ? 0.20 : 0.32))
            Behavior on scale { NumberAnimation { duration: Style.duration(290); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
            Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }
            readonly property bool latin: !/[^\u0000-\u024f\u2000-\u206f]/.test(modelData.text) // others must keep their letters joined
            readonly property var words: stage.synced ? stage.wordsOf(index) : []
            readonly property int sung: { // how many words have begun
              if (!now) return index < stage.current ? words.length : 0
              var n = 0
              while (n < words.length && words[n].at <= stage.position + 40) n++
              return n
            }
            Item {
              id: verse
              visible: stage.synced
              readonly property real room: stage.centered ? Math.min(width, 1740) : width
              width: parent.width
              // Set by hand: a Flow cannot center its lines.
              function arrange() {
                var lines = [[]], wide = [0], tall = 0
                for (var i = 0; i < spoken.count; i++) {
                  var word = spoken.itemAt(i)
                  if (!word) return
                  var last = lines.length - 1
                  if (wide[last] > 0 && wide[last] + word.implicitWidth - word.rightPadding > room) { lines.push([]); wide.push(0); last++ }
                  lines[last].push(word)
                  wide[last] += word.implicitWidth
                  tall = Math.max(tall, word.implicitHeight)
                }
                for (var l = 0; l < lines.length; l++) {
                  if (!lines[l].length) continue
                  var x = stage.centered ? (width - wide[l] + lines[l][lines[l].length - 1].rightPadding) / 2 : 0
                  for (var w = 0; w < lines[l].length; w++) { lines[l][w].x = x; lines[l][w].y = l * tall; x += lines[l][w].implicitWidth }
                }
                height = lines.length * tall
              }
              onRoomChanged: arrange()
              Component.onCompleted: arrange()
              Repeater {
                id: spoken
                model: row.words
                onItemAdded: if (count === row.words.length) Qt.callLater(verse.arrange)
                Text {
                  id: word
                  onImplicitWidthChanged: Qt.callLater(verse.arrange)
                  required property var modelData
                  required property int index
                  readonly property bool begun: row.now && index < row.sung
                  readonly property bool lead: row.now && index === row.sung - 1 && stage.voiced
                  readonly property real voice: lead ? stage.wall.world.voice : 0
                  textFormat: Text.PlainText
                  renderType: Text.CurveRendering
                  text: modelData.text
                  rightPadding: modelData.gap ? Math.round(25 * stage.part) : 0
                  color: lead ? stage.wall.hot : stage.wall.brightInk
                  Behavior on color { ColorAnimation { duration: Style.duration(word.lead ? 50 : 260) } }
                  opacity: !row.now || begun ? (stage.ethereal ? 0.90 : 1) : (stage.ethereal ? 0.34 : 0.42)
                  Behavior on opacity { NumberAnimation { duration: Style.duration(60) } }
                  font.family: stage.wall.face
                  font.weight: stage.ethereal ? Font.DemiBold : Font.Bold
                  font.pixelSize: stage.ethereal ? Math.round(stage.size * 0.86) : stage.size
                  font.letterSpacing: stage.ethereal ? -1.5 : (row.latin ? -2.5 * stage.part : 0)
                  lineHeight: 1.04
                  // Thrown up as it is sung, and held up by the voice
                  property real jump: lead ? 1 : 0
                  Behavior on jump { NumberAnimation { duration: Style.duration(word.lead ? 60 : 240); easing.type: Easing.OutCubic } }
                  transform: [
                    Scale { origin.x: (word.width - word.rightPadding) / 2; origin.y: word.height * 0.8; xScale: 1 + 0.05 * word.jump + 0.06 * word.voice; yScale: 1 + 0.05 * word.jump + 0.20 * word.voice },
                    Translate { y: -7 * word.jump - 10 * word.voice }
                  ]
                }
              }
            }
            Text {
              visible: !stage.synced
              width: parent.width
              textFormat: Text.PlainText
              renderType: Text.CurveRendering
              text: row.modelData.text
              color: stage.wall.brightInk
              font.family: stage.wall.face
              font.weight: Font.Bold
              font.pixelSize: 50
              font.letterSpacing: row.latin ? -1 : 0
              lineHeight: 1.04
              wrapMode: Text.Wrap
            }
            Text {
              width: parent.width
              visible: text !== ""
              textFormat: Text.PlainText
              text: row.modelData.rom
              horizontalAlignment: stage.centered ? Text.AlignHCenter : Text.AlignLeft
              color: stage.wall.ink
              opacity: 0.7
              font.family: stage.wall.face
              font.pixelSize: stage.synced ? Math.round(44 * stage.part) : 28
              wrapMode: Text.Wrap
            }
          }
        }
      }
    }
  }
}

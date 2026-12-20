import QtQuick
import qs.Commons
import qs.Commons as Commons

// One chat at work, set like an entry in a program: whose it is and for how
// long on a quiet line, what it is doing now in large, what it did before below.
Column {
  id: entry
  property var wall: null
  property var about: ({})
  property date now: new Date()
  property int big: 48
  property int lines: 1  // the large text may take
  property int before: 2 // earlier steps to show
  property string extra: "" // how many chats are left out
  readonly property int minutes: Math.max(0, Math.floor((now - new Date(about.started)) / 60000))
  spacing: 0

  component Line: Text {
    textFormat: Text.PlainText
    color: entry.wall.ink
    font.family: entry.wall.face
    font.pixelSize: 27
    elide: Text.ElideRight
    maximumLineCount: 1
  }

  Item {
    width: parent.width; height: 40
    Line {
      anchors { left: parent.left; right: rest.left; rightMargin: 32; baseline: since.baseline }
      text: entry.about.title
      font.weight: Font.Medium
      opacity: 0.62
    }
    Line {
      id: rest
      anchors { right: since.left; rightMargin: text ? 28 : 0; baseline: since.baseline }
      text: entry.extra
      opacity: 0.4
    }
    Line {
      id: since
      anchors.right: parent.right
      text: entry.about.waiting ? entry.wall.t("needsYou") : entry.wall.elapsed(entry.minutes)
      color: entry.about.waiting ? entry.wall.alert : entry.wall.ink
      font.weight: entry.about.waiting ? Font.DemiBold : Font.Normal
      font.features: ({ "tnum": 1 })
      opacity: entry.about.waiting ? 1 : 0.62
    }
  }
  Line {
    width: parent.width
    text: entry.about.steps[0] || entry.wall.t("starting")
    color: entry.wall.brightInk
    font.pixelSize: entry.big; font.weight: Font.DemiBold; font.letterSpacing: -entry.big * 0.018
    lineHeight: 1.06
    wrapMode: Text.Wrap; maximumLineCount: entry.lines
  }
  Item { width: 1; height: 12; visible: earlier.count > 0 }
  Repeater {
    id: earlier
    model: entry.about.steps.slice(1, 1 + entry.before)
    Line {
      required property string modelData
      required property int index
      width: entry.width
      height: 42
      text: modelData
      opacity: 0.5 - index * 0.14
    }
  }
}

import QtQuick
import qs.Commons

// One reading: what it is, in small; how it stands, in large, with what belongs to it; and how full, as a line
Item {
  id: cell
  required property var wall
  property string label: ""
  property string of: ""      // what the label is a part of, or its kind, quieter
  property string aside: ""   // at the right of the label
  property string value: ""
  property string unit: ""    // after the value, small
  property real fill: -1      // 0 to 1; less than 0: no line
  property bool alert: false
  implicitHeight: 82 + (fill < 0 ? 0 : 10)

  component Small: Text {
    textFormat: Text.PlainText
    font.family: cell.wall.face; font.pixelSize: 25; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
    color: cell.wall.ink; opacity: 0.74
  }
  Small { id: named; text: cell.label; width: Math.min(implicitWidth, cell.width); elide: Text.ElideRight }
  Small { anchors.right: parent.right; visible: text !== "" && implicitWidth + named.width + 12 <= cell.width; text: cell.aside; opacity: 0.54 }
  Text {
    id: number
    y: 34
    textFormat: Text.PlainText
    text: cell.value
    font.family: cell.wall.face; font.pixelSize: 38; font.weight: Font.DemiBold; font.letterSpacing: -0.4; font.features: ({ "tnum": 1 })
    color: cell.alert ? cell.wall.alert : cell.wall.brightInk
  }
  Small { anchors { left: number.right; leftMargin: 9; baseline: number.baseline } visible: text !== "" && x + implicitWidth <= cell.width + 2; text: cell.unit }
  Rectangle {
    y: 88; width: parent.width; height: 3
    visible: cell.fill >= 0
    color: Util.alpha(cell.wall.ink, 0.18)
    Rectangle { width: Math.max(3, parent.width * Math.min(1, cell.fill)); height: 3; color: cell.alert ? cell.wall.alert : cell.wall.accent }
  }
}

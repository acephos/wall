import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Commons
import qs.Commons as Commons

// What is left of each plan the owner pays for: two allowances each, with the time until they fill up again
Item { // tells the page its height only: a width asked for from the width given would never settle
  id: row
  required property var wall
  property var plans: []
  property real gap: 28
  readonly property int columns: Math.max(1, plans.length === 4 ? 2 : Math.min(3, plans.length))
  implicitHeight: grid.height

  component Words: Text {
    textFormat: Text.PlainText
    font.family: row.wall.face
    color: row.wall.ink
  }

  Grid {
    id: grid
    columns: row.columns; columnSpacing: row.gap; rowSpacing: 22
    Repeater {
      model: ScriptModel { values: row.wall.rows(row.plans) }
      Item {
        id: entry
        required property string modelData
        readonly property var plan: JSON.parse(modelData)[1]
        width: Math.max(0, Math.floor((row.width - row.gap * (row.columns - 1)) / row.columns))
        implicitHeight: values.y + values.height
        opacity: plan.old ? 0.55 : 1

        Item {
          id: mark
          width: 24; height: 28
          Image {
            id: logo
            anchors.centerIn: parent
            width: 22; height: 22; sourceSize: Qt.size(44, 44)
            fillMode: Image.PreserveAspectFit
            source: row.wall.planMark(entry.plan.id)
            visible: false; layer.enabled: true
          }
          Rectangle { id: paint; anchors.fill: logo; color: row.wall.accent; visible: false; layer.enabled: true }
          MultiEffect { // the mark in the wall's own color
            anchors.fill: logo; source: paint
            visible: logo.status === Image.Ready
            maskEnabled: true; maskSource: logo; maskThresholdMin: 0.5; maskSpreadAtMin: 1
          }
          Words {
            anchors.centerIn: parent
            visible: logo.status === Image.Error || logo.status === Image.Null
            text: "\u{F06A9}"
            font.family: Style.font.family; font.pixelSize: 24
            color: row.wall.accent
          }
        }
        Words {
          id: name
          anchors { left: mark.right; leftMargin: 8; verticalCenter: mark.verticalCenter }
          text: entry.plan.name
          font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78
        }
        Row {
          id: values
          anchors { top: mark.bottom; topMargin: 6 }
          spacing: 14
          Repeater {
            model: entry.plan.parts
            Item {
              id: part
              required property var modelData
              required property int index
              readonly property int rest: row.wall.planLeft(modelData)
              readonly property bool low: rest <= 10
              width: Math.max(0, Math.floor((entry.width - values.spacing * (entry.plan.parts.length - 1)) / entry.plan.parts.length))
              height: bar.y + bar.height
              Words {
                id: number
                text: Commons.I18n.formatNumber(part.rest) + "%"
                color: part.low ? row.wall.alert : row.wall.brightInk
                font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
              }
              Words { // which allowance: over its number, the first one behind the plan's name if there is room
                readonly property real from: part.index === 0 ? name.x + name.width + 7 : 0
                x: from; y: name.y + name.baselineOffset - baselineOffset - values.y
                visible: part.index > 0 || from + implicitWidth <= part.width
                width: part.width - from
                text: row.wall.planPart(part.modelData)
                font.pixelSize: 19; font.weight: Font.Medium; opacity: 0.6
                elide: Text.ElideRight
              }
              Words {
                id: until
                anchors { right: parent.right; baseline: number.baseline }
                text: row.wall.planUntil(part.modelData, part.width < 170)
                font.pixelSize: 21; font.weight: Font.Medium; font.features: ({ "tnum": 1 }); opacity: 0.6
              }
              Rectangle {
                id: bar
                anchors { top: number.bottom; topMargin: 10 }
                width: parent.width; height: 4
                color: Util.alpha(row.wall.ink, 0.16)
                Rectangle { width: parent.width * part.rest / 100; height: 4; color: part.low ? row.wall.alert : row.wall.accent }
              }
            }
          }
        }
      }
    }
  }
}

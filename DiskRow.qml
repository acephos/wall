import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// Every disk of this machine: how full it is, and how busy
Row {
  id: row
  required property var wall
  property var disks: []
  property real gap: 28
  spacing: gap

  component Words: Text {
    textFormat: Text.PlainText
    font.family: row.wall.face
    color: row.wall.ink
  }
  // 39 / 121 GB, 741 GB / 1 TB
  function amount(gb, unit) { return gb >= 999.5 ? Commons.I18n.formatNumber(gb / 1000, gb % 1000 < 50 || gb % 1000 > 950 ? 0 : 1) + " TB" : Commons.I18n.formatNumber(gb) + (unit ? " GB" : "") }

  Repeater {
    model: ScriptModel { values: row.wall.rows(row.disks) }
    Item {
      required property string modelData
      readonly property var disk: JSON.parse(modelData)[1]
      width: (row.width - row.gap * (row.disks.length - 1)) / row.disks.length
      implicitHeight: bar.y + bar.height
      Words {
        id: icon
        text: disk.kind === "ssd" ? "\u{F061A}" : disk.kind === "usb" ? "\u{F129E}" : "\u{F02CA}"
        font.family: Style.font.family; font.pixelSize: 24
        color: disk.low ? row.wall.alert : row.wall.accent
      }
      Words {
        id: name
        anchors { left: icon.right; leftMargin: 10; verticalCenter: icon.verticalCenter }
        text: row.wall.t(disk.kind)
        font.pixelSize: 21; font.weight: Font.Medium; opacity: 0.78
      }
      Words {
        anchors { right: parent.right; verticalCenter: icon.verticalCenter }
        visible: typeof disk.busy === "number"
        text: visible ? row.wall.t("busy").arg(Commons.I18n.formatNumber(disk.busy) + "%") : ""
        color: disk.busy >= 90 ? row.wall.alert : row.wall.ink
        opacity: disk.busy >= 90 ? 1 : 0.6
        font.pixelSize: 21; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
      }
      Words {
        id: value
        anchors { top: icon.bottom; topMargin: 8 }
        text: row.amount(disk.used, disk.size >= 999.5) + " / " + row.amount(disk.size, true)
        color: disk.low ? row.wall.alert : row.wall.brightInk
        font.pixelSize: 29; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 })
      }
      Rectangle {
        id: bar
        anchors { top: value.bottom; topMargin: 10 }
        width: parent.width; height: 4
        color: Util.alpha(row.wall.ink, 0.16)
        Rectangle { width: Math.max(4, parent.width * Math.min(1, disk.used / Math.max(1, disk.size))); height: 4; color: disk.low ? row.wall.alert : row.wall.accent }
      }
    }
  }
}

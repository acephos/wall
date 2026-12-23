import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// Everything measured, on one grid of three: this computer, its disks, what is left of the owner's plans, and a
// quiet line with what seldom changes. Two sizes of text, so what matters is found first.
Item { // tells the page its height only: a width asked for from the width given would never settle
  id: page
  required property var wall
  property var machine: ({})
  property var plans: []
  readonly property real gap: 36
  readonly property real part: Math.floor((width - 2 * gap) / 3)
  implicitHeight: column.height

  Wording { id: said; wall: page.wall; machine: page.machine }
  readonly property var machineCells: said.machineCells
  readonly property var diskCells: said.diskCells
  function num(value, unit, decimals) { return said.num(value, unit, decimals) }
  readonly property var planCells: {
    var out = []
    plans.forEach(function(p) { p.pools.forEach(function(q) { out.push({ name: p.name, of: q.name.replace(" and ", ", "), old: p.old, parts: q.parts }) }) })
    return out.slice(0, 6)
  }
  readonly property var facts: {
    var m = machine || {}, spk = m.speaker
    return [[wall.t("fan"), m.fans && m.fans.length ? num(m.fans[0], "") : "—"], [wall.t("uptime"), m.uptime || "—"], [wall.t("backup"), wall.day(m.backup)], [wall.t("update"), wall.day(m.update)]]
      .concat(spk ? [[String(spk.name || ""), num(spk.pct, "%"), spk.pct <= 15]] : [])
  }

  component Small: Text {
    textFormat: Text.PlainText
    font.family: page.wall.face; font.pixelSize: 25; font.weight: Font.Medium; font.features: ({ "tnum": 1 })
    color: page.wall.ink; opacity: 0.74
  }
  component Cells: Grid {
    id: cells
    property var list: []
    visible: list.length > 0
    columns: 3; columnSpacing: page.gap; rowSpacing: 22
    Repeater {
      model: ScriptModel { values: page.wall.rows(cells.list) }
      Cell {
        required property string modelData
        readonly property var it: JSON.parse(modelData)[1]
        wall: page.wall; width: page.part
        label: it.label; aside: it.aside || ""; value: it.value; unit: it.unit; alert: it.alert; fill: it.fill === undefined ? -1 : it.fill
      }
    }
  }

  Column {
    id: column
    width: parent.width
    spacing: 22
    Cells { list: page.machineCells }
    Cells { list: page.diskCells }
    Grid { // what is left: of the session, and of the week
      visible: page.planCells.length > 0
      columns: 3; columnSpacing: page.gap; rowSpacing: 22
      Repeater {
        model: ScriptModel { values: page.wall.rows(page.planCells) }
        Column {
          id: plan
          required property string modelData
          readonly property var it: JSON.parse(modelData)[1]
          readonly property bool spent: it.parts.some(function(p) { return page.wall.planLeft(p) <= 0 }) // then the rest of it is of no use
          width: page.part
          spacing: 6
          opacity: it.old ? 0.55 : 1
          Item {
            width: parent.width; height: 34
            Small { id: tool; text: plan.it.name; width: Math.min(implicitWidth, parent.width); elide: Text.ElideRight }
            Small { x: tool.width + 8; width: parent.width - x; text: plan.it.of; opacity: 0.5; fontSizeMode: Text.HorizontalFit; minimumPixelSize: 21; elide: Text.ElideRight; height: 34 }
          }
          Repeater {
            model: plan.it.parts
            Item {
              id: share
              required property var modelData
              readonly property int rest: page.wall.planLeft(modelData)
              readonly property color hue: rest <= 10 ? page.wall.alert : page.wall.accent
              width: plan.width; height: 42
              Small { width: 92; anchors.baseline: rest_.baseline; text: page.wall.planPart(share.modelData); elide: Text.ElideRight }
              Small { id: rest_; x: 96; width: 78; horizontalAlignment: Text.AlignRight; text: page.num(share.rest, "%"); font.pixelSize: 30; font.weight: Font.DemiBold; color: share.rest <= 10 ? page.wall.alert : page.wall.brightInk; opacity: plan.spent && share.rest > 0 ? 0.5 : 1 }
              Small { anchors { right: parent.right; baseline: rest_.baseline } text: page.wall.planUntil(share.modelData); opacity: 0.6 }
              Rectangle {
                y: 39; width: parent.width; height: 3
                color: Util.alpha(page.wall.ink, 0.18)
                Rectangle { width: parent.width * share.rest / 100; height: 3; color: share.hue; opacity: plan.spent && share.rest > 0 ? 0.45 : 1 }
              }
            }
          }
        }
      }
    }
    Item {
      width: parent.width; height: 30
      Row {
        id: quiet
        readonly property real words: { var w = 0; for (var i = 0; i < children.length; i++) if (children[i].fact) w += children[i].width; return w }
        spacing: Math.max(12, Math.min(150, (page.width - words) / Math.max(1, page.facts.length - 1)))
        Repeater {
          model: ScriptModel { values: page.wall.rows(page.facts) }
          Row {
            required property string modelData
            readonly property var fact: JSON.parse(modelData)[1]
            spacing: 7
            Small { text: fact[0]; font.pixelSize: 23; opacity: 0.6 }
            Small { text: fact[1]; font.pixelSize: 23; font.weight: Font.DemiBold; opacity: 0.92; color: fact[2] ? page.wall.alert : page.wall.ink }
          }
        }
      }
    }
  }
}

import QtQuick
import qs.Commons as Commons

// What a computer's readings are called and how they are written, the same on both walls
QtObject {
  id: page
  required property var wall
  property var machine: ({})

  function num(value, unit, decimals) { return value === undefined || value === null ? "—" : Commons.I18n.formatNumber(value, decimals || 0) + unit }
  function amount(gb) { return gb >= 999.5 ? Commons.I18n.formatNumber(gb / 1000, gb % 1000 < 50 || gb % 1000 > 950 ? 0 : 1) + " TB" : Commons.I18n.formatNumber(gb) + " GB" }
  readonly property var machineCells: {
    var m = machine || {}
    return [{ label: wall.t("cpu"), value: num(m.cpu, "%"), unit: typeof m.temp === "number" ? num(m.temp, "°") : "", alert: m.cpu >= 85 || m.temp >= 95 }]
      .concat((m.gpus || []).map(function(g) { return { label: page.wall.t(g.kind), value: page.num(g.busy, "%"), unit: typeof g.temp === "number" ? page.num(g.temp, "°") : "", alert: g.busy >= 90 || g.temp >= 95 } }),
        [{ label: wall.t("memory"), value: m.free ? num(m.free, " GB", 1) : "—", unit: wall.t("free"), alert: typeof m.free === "number" && m.free < 1 }])
  }
  readonly property var diskCells: (machine && machine.disks || []).map(function(d) {
    return { label: page.wall.t(d.kind), aside: d.busy >= 1 ? page.wall.t("busy").arg(page.num(d.busy, "%")) : "", value: page.amount(d.used), unit: page.wall.t("ofAll").arg(d.size < 999.5 ? page.num(d.size, "") : page.amount(d.size)), fill: d.used / Math.max(1, d.size), alert: !!d.low }
  })
}

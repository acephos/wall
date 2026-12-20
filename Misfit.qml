import QtQuick
import qs.Commons

// One digit of the strange clock, dealt a new typeface, tilt and size every
// time. The dice are the digit's own time, so both walls deal alike.
Item {
  id: misfit
  property var wall: null
  property string text: ""
  property int deal: 0
  property real lean: 1 // less of it all for small ones
  readonly property int pick: wall.roll(deal)
  readonly property real grow: 0.86 + (Math.floor(pick / 64) % 8) * 0.025
  property real kick: 1

  onTextChanged: { kick = 1.22; settle.restart() }
  NumberAnimation { id: settle; target: misfit; property: "kick"; to: 1; duration: Style.duration(240); easing.type: Easing.OutCubic }

  TextMetrics { id: ink; text: misfit.text; font.family: misfit.wall.faceAt(misfit.pick % 16); font.weight: misfit.wall.weightAt(misfit.pick % 16); font.pixelSize: 200 }
  Text {
    id: glyph
    readonly property rect tight: ink.tightBoundingRect
    readonly property real fit: tight.height > 0 && tight.width > 0 ? Math.min(misfit.height / tight.height, misfit.width / tight.width) * misfit.grow : 1
    textFormat: Text.PlainText
    renderType: Text.CurveRendering
    text: misfit.text
    font.family: misfit.wall.faceAt(misfit.pick % 16)
    font.weight: misfit.wall.weightAt(misfit.pick % 16)
    font.pixelSize: Math.max(8, Math.round(200 * fit))
    color: misfit.wall.mad[Math.floor(misfit.pick / 16) % misfit.wall.mad.length]
    x: misfit.width / 2 - fit * (tight.x + tight.width / 2)
    y: misfit.height / 2 - fit * (tight.y + tight.height / 2) - baselineOffset
    transform: [
      Rotation { origin.x: misfit.width / 2 - glyph.x; origin.y: misfit.height / 2 - glyph.y; angle: (Math.floor(misfit.pick / 512) % 17 - 8) * 1.3 * misfit.lean },
      Scale { origin.x: misfit.width / 2 - glyph.x; origin.y: misfit.height / 2 - glyph.y; xScale: misfit.kick; yScale: misfit.kick }
    ]
  }
}

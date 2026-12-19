import QtQuick
import qs.Commons

// One line of light that runs across both monitors. Each wall draws its own
// part of it. A pulse crosses every few seconds, timed by the system clock, so
// it leaves one screen as it enters the other.
Item {
  id: line

  property real from: 0         // where this screen starts along the whole line
  property real total: width    // length of the whole line, the gap included
  property real nodeX: 0        // this machine's end of the line
  property bool nodeFirst: true // the line runs right from the node, or left to it
  property bool linked: false
  property bool running: true
  property color ink: "white"
  property color accent: "white"

  readonly property int every: 6000
  readonly property int crossing: 2600
  property real pulse: -1000    // center of the pulse, along the whole line
  property bool rightward: true
  readonly property real near: pulseRun.running ? Math.max(0, 1 - Math.abs(pulse - from - nodeX) / 260) : 0

  height: 2
  opacity: linked ? 1 : 0.6
  Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }

  Rectangle {
    x: line.nodeFirst ? line.nodeX : 0
    width: line.nodeFirst ? line.width - x : line.nodeX
    height: parent.height
    // Away: the line fades out before it reaches the other screen.
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: Util.alpha(line.linked ? line.accent : line.ink, line.linked ? 0.55 : line.nodeFirst ? 0.3 : 0) }
      GradientStop { position: 1; color: Util.alpha(line.linked ? line.accent : line.ink, line.linked ? 0.55 : line.nodeFirst ? 0 : 0.3) }
    }
  }

  Item {
    anchors.fill: parent
    visible: pulseRun.running
    Rectangle {
      width: 420; height: 4; y: -1
      x: line.pulse - line.from - (line.rightward ? width : 0)
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: line.rightward ? 0 : 1; color: "transparent" }
        GradientStop { position: line.rightward ? 1 : 0; color: "#fff3d6" }
      }
    }
    Rectangle {
      width: 10; height: 10; radius: 5; y: -4
      x: line.pulse - line.from - 5
      color: "#fff3d6"
    }
  }

  Rectangle {
    x: line.nodeX - width / 2
    anchors.verticalCenter: parent.verticalCenter
    width: 46; height: 46; radius: 23
    color: Util.alpha(line.accent, 0.32 * line.near)
  }
  Rectangle {
    x: line.nodeX - width / 2
    anchors.verticalCenter: parent.verticalCenter
    width: 18; height: 18; radius: 9
    color: line.linked ? line.accent : "#12100e"
    border.width: line.linked ? 0 : 3
    border.color: Util.alpha(line.ink, 0.5)
  }

  function cross() {
    var now = Date.now()
    tick.interval = line.every - now % line.every
    // A timer may fire just before the mark; that one only waits again.
    if (tick.interval > line.every - 500 && line.linked && Style.duration(100) > 0) {
      line.rightward = Math.floor(now / line.every) % 2 === 0
      pulseRun.restart()
    }
    tick.start()
  }
  onRunningChanged: if (running) cross(); else { tick.stop(); pulseRun.stop() }
  Component.onCompleted: if (running) cross()
  Timer { id: tick; onTriggered: line.cross() }
  NumberAnimation {
    id: pulseRun
    target: line
    property: "pulse"
    from: line.rightward ? 0 : line.total
    to: line.rightward ? line.total : 0
    duration: line.crossing
  }
}

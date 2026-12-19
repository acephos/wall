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
  property var world: null
  property real progress: -1    // how much of the song has played, or -1 for no song
  readonly property bool song: progress >= 0
  readonly property real start: 93 // the main wall's end of the whole line
  readonly property real head: start + (total - start) * Math.min(1, Math.max(0, progress)) - from
  property color ink: "white"
  property color accent: "white"

  // Every six seconds it takes 2.6 to cross, by the shared time.
  readonly property real beat: world.t % 6
  readonly property bool crossing: linked && !song && beat < 2.6
  readonly property bool rightward: Math.floor(world.t / 6) % 2 === 0
  readonly property real pulse: !crossing ? -1000 : total * (rightward ? beat / 2.6 : 1 - beat / 2.6)
  readonly property real near: crossing ? Math.max(0, 1 - Math.abs(pulse - from - nodeX) / 260) : 0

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
      GradientStop { position: 0; color: Util.alpha(line.linked ? line.accent : line.ink, line.linked ? (line.song ? 0.28 : 0.55) : line.nodeFirst ? 0.3 : 0) }
      GradientStop { position: 1; color: Util.alpha(line.linked ? line.accent : line.ink, line.linked ? (line.song ? 0.28 : 0.55) : line.nodeFirst ? 0 : 0.3) }
    }
  }

  // While a song plays the line is its progress, filling from one wall to the other.
  Rectangle {
    x: line.nodeFirst ? line.nodeX : 0; y: -1
    width: Math.max(0, Math.min(line.head, line.nodeFirst ? line.width : line.nodeX) - x); height: 4
    visible: line.song
    color: line.accent
  }
  Rectangle {
    x: line.head - width / 2; y: 1 - height / 2
    width: 54; height: 54; radius: 27
    visible: line.song
    color: Util.alpha(line.accent, 0.28)
  }
  Rectangle {
    x: line.head - width / 2; y: 1 - height / 2
    width: 22; height: 22; radius: 11
    visible: line.song
    color: "#fff3d6"
  }

  Item {
    anchors.fill: parent
    visible: line.crossing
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
    width: line.song ? 10 : 18; height: width; radius: width / 2
    color: line.linked ? line.accent : "#12100e"
    border.width: line.linked ? 0 : 3
    border.color: Util.alpha(line.ink, 0.5)
  }
}

import QtQuick
import Quickshell.Io
import qs.Commons

// What moves on both walls at once. Both machines keep the same time, so each
// computes the effects from its own clock; only what the clock cannot tell
// (news, how busy they are, the music) travels over the link.
Item {
  id: world

  property var wall: null
  property bool running: false

  property real t: 0
  // Every six seconds a pulse takes 2.6 to run along the line, there and back
  // by turns: how far it is, 0 to 1, or -1 in between.
  property bool rightward: true
  property real pulse: -1
  property bool wave: false // one is rolling over the walls
  function follow() {
    var turn = t % 6
    rightward = t % 12 < 6
    pulse = turn >= 2.6 ? -1 : rightward ? turn / 2.6 : 1 - turn / 2.6
    wave = t % 60 < 4.35 || (news.z >= 0 && news.z <= 4.35)
  }
  onTChanged: follow()
  onNewsChanged: follow()
  property real bond: wall.bonded ? 1 : 0
  readonly property vector2d touch: Qt.vector2d(1080 + wall.gap / 2, 700)
  property real energy: Math.min(1, (wall.feed.agents.total + wall.link.busy) / 4)
  // Somebody waits for an answer, on either machine: the eyes will not let go.
  property real alarm: wall.feed.agents.active.some(function(chat) { return chat.waiting }) || wall.link.waiting > 0 ? 1 : 0
  property real song: wall.songLight && (wall.songAcross || !wall.side) ? 1 : 0
  property real position: 0 // of the song, 0 to 1
  readonly property real lineY: wall.lineY
  // A song sounds along the line across both walls, or along the main wall's
  // own progress bar when that is all there is.
  readonly property var bar: wall.songAcross || wall.side ? null : wall.songBar
  readonly property real lineEnds: 1080 + wall.gap + 2160 - 84
  property real stringY: lineY
  property real ends: lineEnds
  property vector2d from: Qt.vector2d(93, 38)
  readonly property real head: from.x + (ends - from.x) * position
  function place() {
    var at = bar ? bar.mapToItem(null, 0, bar.height / 2) : null
    stringY = at ? at.y : lineY
    ends = at ? at.x + bar.width : lineEnds
    from = at ? Qt.vector2d(at.x, 17) : Qt.vector2d(93, 38)
  }
  property vector4d low: Qt.vector4d(0, 0, 0, 0)
  property vector4d high: Qt.vector4d(0, 0, 0, 0)
  // Easy on the eyes in a dark room, a little brighter for a song
  property real dim: wall.strange ? (wall.songLight ? 0.14 : 0.2) : wall.songLight ? 0.24 : 0.5
  Behavior on dim { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic } }
  property vector4d news: Qt.vector4d(0, 0, -1, 1)

  Behavior on bond { NumberAnimation { duration: Style.duration(3200); easing.type: Easing.InOutSine } }
  Behavior on energy { NumberAnimation { duration: Style.duration(1200) } }
  Behavior on alarm { NumberAnimation { duration: Style.duration(900); easing.type: Easing.OutCubic } }
  Behavior on song { NumberAnimation { duration: Style.duration(700); easing.type: Easing.OutCubic } }

  // ---- News: a wave that starts on one machine and rolls over both ----
  property var mine: ({ at: 0, kind: 1, x: 0 })
  readonly property var latest: wall.link.news && wall.link.news.at > mine.at ? wall.link.news : mine
  // A little ahead, so the other machine hears of it before it starts.
  function tell(kind, x) { mine = { at: Date.now() + 600, kind: kind, x: x } }

  property int seenTotal: -1
  property int seenWaiting: 0
  Connections {
    target: world.wall
    function onFeedChanged() {
      var agents = world.wall.feed.agents
      var waiting = agents.active.filter(function(chat) { return chat.waiting }).length
      var here = world.wall.side ? world.lineEnds : 93
      if (world.seenTotal >= 0) {
        if (waiting > world.seenWaiting) world.tell(2, here)
        else if (agents.total < world.seenTotal) world.tell(1, here)
      }
      world.seenTotal = agents.total
      world.seenWaiting = waiting
    }
  }
  readonly property bool met: bond === 1
  // The hands have just met.
  onMetChanged: if (met && !wall.side) tell(1, 1080 + wall.gap / 2)

  // ---- Music: loudness in eight bands, heard on omace ----
  // Bluetooth sound arrives late, so the picture waits for it on both screens.
  readonly property int lag: 230
  property var heard: []
  function hear(beat) {
    heard.push(beat)
    if (heard.length > 60) heard.shift()
  }
  property var unsent: []
  property var bands: [0, 0, 0, 0, 0, 0, 0, 0]

  Process {
    running: !world.wall.side && world.wall.musicActive && world.wall.playerIsPlaying && world.wall.shown
    command: ["cava", "-p", decodeURIComponent(String(Qt.resolvedUrl("cava.conf")).replace("file://", ""))]
    stdout: SplitParser {
      onRead: function(line) {
        var levels = line.split(";").slice(0, 8).map(Number)
        if (levels.length < 8 || levels.some(isNaN)) return
        var beat = { at: Date.now(), beat: levels }
        world.hear(beat)
        // In pairs: half the messages, and still well ahead of the lag.
        world.unsent.push(beat)
        if (world.unsent.length < 2) return
        world.wall.send({ beats: world.unsent })
        world.unsent = []
      }
    }
  }

  function tick() {
    var now = Date.now()
    t = (now % 3600000) / 1000
    var since = (now - latest.at) / 1000
    news = Qt.vector4d(latest.x, lineY, since < 5 ? since : -1, latest.kind)
    if (!wall.side) wall.advance()
    if (song > 0) {
      place()
      var target = null
      while (heard.length && heard[0].at <= now - lag) target = heard.shift()
      var next = []
      for (var i = 0; i < 8; i++) {
        var level = target ? target.beat[i] / 100 : bands[i] * 0.93
        next.push(level > bands[i] ? bands[i] + (level - bands[i]) * 0.7 : bands[i] + (level - bands[i]) * 0.22)
      }
      bands = next
      low = Qt.vector4d(next[0], next[1], next[2], next[3])
      high = Qt.vector4d(next[4], next[5], next[6], next[7])
    }
  }
  Timer {
    // Quick while something crosses the screens, calm in between
    readonly property bool crossing: world.wall.strange || world.wave || world.news.z >= 0 || (world.bond > 0 && world.bond < 1) || (world.bond === 1 && world.song === 0 && world.pulse >= 0)
    interval: Math.round(1000 / (crossing ? world.wall.conf.fast : world.wall.conf.fps)); repeat: true; triggeredOnStart: true
    running: world.running && Style.duration(100) > 0
    onTriggered: world.tick()
  }
}

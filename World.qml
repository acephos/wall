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
  property real dim: wall.pour ? 0.04 : wall.strange ? (wall.songLight ? 0.14 : 0.2) : wall.songLight ? 0.24 : 0.5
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
    if (wall.lively) listen(beat)
    if (wall.pour) keep(beat)
  }
  // Drum hits, found in the beats themselves, so both walls find the same ones
  // at the same time: { at, x: where on the line it strikes, power }.
  property var hits: []
  property var ear: ({ bass: 20, top: 20, lastBass: 0, lastTop: 0, hit: 0, tick: 0 })
  property double ticked: 0 // the last sharp sound, a snare or a hat
  function listen(beat) {
    var b = beat.beat, bass = Math.max(b[0], b[1], b[2]), top = (b[5] + b[6] + b[7]) / 3
    // Never more than three a second: it should thump, not strobe.
    if (bass > 34 && bass > ear.bass * 1.16 && bass > ear.lastBass + 5 && beat.at - ear.hit > 340) {
      ear.hit = beat.at
      hits.push({ at: beat.at + lag, x: 60 + (beat.at * 7919 % 3173), power: Math.min(1, 0.45 + bass / 180) })
      if (hits.length > 8) hits.shift()
    }
    if (top > 16 && top > ear.top * 1.3 && top > ear.lastTop + 4 && beat.at - ear.tick > 260) {
      ear.tick = beat.at
      ticked = beat.at + lag
    }
    ear.bass += (bass - ear.bass) * 0.09
    ear.top += (top - ear.top) * 0.09
    ear.lastBass = bass
    ear.lastTop = top
  }
  property vector4d waves: Qt.vector4d(-1, -1, -1, -1)  // seconds since the last four hits
  property vector4d strikes: Qt.vector4d(0, 0, 0, 0)    // and where they struck
  property real kick: 0  // the last one, dying away
  property real snap: 0  // the same for the sharp sounds
  property real turn: 0  // a throw of the dice for each hit
  property real loud: 0
  property real voice: 0 // how hard is being sung, against the last seconds
  property real calm: 0.3
  property real mouth: wall.singing ? 1 : 0 // open behind the line that is sung
  property real tall: wall.sungHeight / 2
  Behavior on tall { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
  Behavior on mouth { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
  function pound(now) {
    var ages = [-1, -1, -1, -1], at = [0, 0, 0, 0], slot = 0, punch = 0
    for (var i = hits.length - 1; i >= 0 && slot < 4; i--) {
      var age = (now - hits[i].at) / 1000
      if (age < 0) continue
      if (slot === 0) {
        punch = hits[i].power * Math.min(1, age / 0.03) * Math.exp(-age * 5.5)
        turn = (hits[i].at * 104729 % 9973) / 9973
      }
      if (age < 1.5) { ages[slot] = age; at[slot] = hits[i].x }
      slot++
    }
    waves = Qt.vector4d(ages[0], ages[1], ages[2], ages[3])
    strikes = Qt.vector4d(at[0], at[1], at[2], at[3])
    kick = punch
    var since = (now - ticked) / 1000
    snap = since < 0 || since > 2 ? 0 : Math.exp(-since * 8)
    var sung = (bands[3] + bands[4] + bands[5]) / 3
    calm += (sung - calm) * 0.02
    var want = Math.max(0, Math.min(1, (sung - calm * 0.5) / Math.max(0.12, calm) * 0.7))
    voice += (want - voice) * (want > voice ? 0.6 : 0.25)
    loud += (Math.max(bands[1], bands[2], bands[3], bands[4]) - loud) * 0.12
  }
  // ---- What was heard lately, for the ribbons to carry along ----
  // Every twentieth of a second by the clock, so both walls carry the same.
  property var kept: ({})
  property double newest: 0
  property real phase: 0
  property var past: { var none = Qt.matrix4x4(0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0); return [none, none, none, none, none, none, none, none] }
  function keep(beat) {
    var step = Math.floor(beat.at / 50), had = kept[step]
    kept[step] = had ? had.map(function(level, i) { return Math.max(level, beat.beat[i]) }) : beat.beat
  }
  function recall(now) {
    var step = Math.floor(now / 50)
    phase = now / 50 - step
    if (step === newest) return
    newest = step
    for (var old in kept) if (old < step - 60) delete kept[old]
    // Three levels to a number, sixteen numbers to a matrix
    var all = [], last = null
    for (var j = 47; j >= 0; j--) { // a step without news keeps a little of the one before
      last = kept[step - j] || (last ? last.map(function(level) { return level * 0.86 }) : [0, 0, 0, 0, 0, 0, 0, 0])
      for (var b = 0; b < 8; b++) all[j * 8 + b] = Math.round(Math.max(0, Math.min(100, last[b])) * 2.5)
    }
    var made = []
    for (var m = 0; m < 8; m++) {
      var n = []
      for (var i = 0; i < 16; i++) { var at = (m * 16 + i) * 3; n.push(all[at] + 256 * all[at + 1] + 65536 * all[at + 2]) }
      made.push(Qt.matrix4x4(n[0], n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12], n[13], n[14], n[15]))
    }
    past = made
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
      if (wall.lively) pound(now)
      if (wall.pour) recall(now - lag)
    }
  }
  Timer {
    // Quick while something crosses the screens, calm in between
    readonly property bool crossing: world.wall.lively || world.wave || world.news.z >= 0 || (world.bond > 0 && world.bond < 1) || (world.bond === 1 && world.song === 0 && world.pulse >= 0)
    interval: Math.round(1000 / (crossing ? world.wall.conf.fast : world.wall.conf.fps)); repeat: true; triggeredOnStart: true
    running: world.running && Style.duration(100) > 0
    onTriggered: world.tick()
  }
}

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
  property real energy: Math.min(1, (wall.feed.agents.total + wall.link.busy + wall.jobs.length) / 4)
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
  property real dim: wall.tallLayout ? 0.04 : wall.strange ? (wall.songLight ? 0.14 : 0.2) : wall.songLight ? 0.24 : 0.5
  Behavior on dim { NumberAnimation { duration: Style.duration(260); easing.type: Easing.OutCubic } }
  property vector4d news: Qt.vector4d(0, 0, -1, 1)

  Behavior on bond { NumberAnimation { duration: Style.duration(3200); easing.type: Easing.InOutSine } }
  Behavior on energy { NumberAnimation { duration: Style.duration(1200) } }
  Behavior on alarm { NumberAnimation { duration: Style.duration(900); easing.type: Easing.OutCubic } }
  Behavior on song { NumberAnimation { duration: Style.duration(world.wall.tallLayout ? 380 : 700); easing.type: Easing.OutCubic } }

  // ---- News: a wave that starts on one machine and rolls over both ----
  property var mine: ({ at: 0, kind: 1, x: 0 })
  readonly property var latest: wall.link.news && wall.link.news.at > mine.at ? wall.link.news : mine
  // A little ahead, so the other machine hears of it before it starts.
  function tell(kind, x) { mine = { at: wall.now() + 600, kind: kind, x: x } }

  property int seenTotal: -1
  property int seenWaiting: 0
  property real seenEnd: 0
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
      // A job that ended here: gold when it worked, rose when it failed
      var ended = world.wall.feed.work ? world.wall.feed.work.ended : null
      if (ended && ended.at !== world.seenEnd) {
        if (Date.now() - ended.at < 8000) world.tell(ended.ok ? 1 : 2, here)
        world.seenEnd = ended.at
      }
    }
  }
  readonly property bool met: bond === 1
  // The hands have just met.
  onMetChanged: if (met && !wall.side && !wall.tallLayout) tell(1, 1080 + wall.gap / 2)

  // ---- Music, as `wall ear` hears it on the main machine ----
  // Each frame is { at, beat: eight bands, kick, note, snap, pitch, clap }, with the
  // moment it sounded. It reaches the room later, by as much as the speaker
  // needs; both walls wait for that moment, less the time a picture takes.
  property real delay: 140
  readonly property real lag: Math.max(85, delay + (wall.side ? 0 : wall.conf.sync) - 25)
  property var heard: []
  property var hits: []  // drums: { at, x: where on the line, power }
  property var notes: [] // { at, pitch, power }
  property var sharp: ({ at: 0, power: 0 }) // the last high sound due, and those to come
  property var sharps: []
  property var clapped: [] // snares and claps: { at, x: where they fold the ribbons, power }
  function hear(frame) {
    var b = frame.beat
    if (wall.painter) wall.painter.hear(frame)
    heard.push(frame)
    if (heard.length > 60) heard.shift()
    if (b[8] > 0) { hits.push({ at: frame.at, x: 60 + (frame.at * 7919 % 3173), power: b[8] / 100 }); if (hits.length > 8) hits.shift()
      if (!rings.length || frame.at - rings[rings.length - 1] > 540) { rings.push(frame.at); if (rings.length > 10) rings.shift() } }
    if (b[9] > 0) { notes.push({ at: frame.at, pitch: b[11] / 100, power: b[9] / 100 }); if (notes.length > 12) notes.shift() }
    if (b[12] > 0) { clapped.push({ at: frame.at, x: 150 + (frame.at * 6151 % 2700), power: b[12] / 100 }); if (clapped.length > 8) clapped.shift() }
    if (b[10] > 0) { sharps.push({ at: frame.at, power: b[10] / 100 }); if (sharps.length > 8) sharps.shift() }
  }
  property vector4d waves: Qt.vector4d(-1, -1, -1, -1)  // seconds since the last four drums
  property vector4d strikes: Qt.vector4d(0, 0, 0, 0)    // and where they struck
  // Every blow keeps what it struck swinging until it dies away: these are the
  // sums of that, by the exact answer of a damped string to a blow, so both
  // walls see the same without telling each other. See shaders/ribbons.vert.
  property vector4d drum: Qt.vector4d(0, 0, 0, 0)     // the light, middle and heavy ribbons lifted, and all aside
  property vector4d string0: Qt.vector4d(0, 0, 0, 0)  // the string of the low notes, in each of its four shapes
  property vector4d string1: Qt.vector4d(0, 0, 0, 0)  // the middle ones
  property vector4d string2: Qt.vector4d(0, 0, 0, 0)  // and the high ones
  property vector4d lamp0: Qt.vector4d(0, 0, 0, 0)    // the last two low notes: how bright, and their pitch
  property vector4d lamp1: Qt.vector4d(0, 0, 0, 0)
  property vector4d lamp2: Qt.vector4d(0, 0, 0, 0)
  property vector4d claps: Qt.vector4d(0, 0, 0, 0)    // the last two claps: how far they wring, and where
  // For the water wall. Drums that reach the lake run over it for seconds, so not every one of them does.
  property var rings: []
  property vector4d rings0: Qt.vector4d(-1, -1, -1, -1) // seconds since the last eight
  property vector4d rings1: Qt.vector4d(-1, -1, -1, -1)
  property vector4d drops0: Qt.vector4d(-1, 0, -1, 0)   // the last six notes: seconds since, and where over both walls
  property vector4d drops1: Qt.vector4d(-1, 0, -1, 0)
  property vector4d drops2: Qt.vector4d(-1, 0, -1, 0)
  property vector4d soft0: Qt.vector4d(0, 0, 0, 0)      // the eight bands, followed softly
  property vector4d soft1: Qt.vector4d(0, 0, 0, 0)
  // A fish leaps now and then by the clock, and with many of the drums: seconds since the last four, and where.
  // Where is x over both walls plus a fraction that is how far out (meters / 400), anywhere there is open water
  property vector4d leaps: Qt.vector4d(-1, 0, -1, 0)
  property vector4d leaps2: Qt.vector4d(-1, 0, -1, 0)
  // How far out the open water reaches, every 45 units from x = 15 (from the land maps, kept short of the
  // shore and of the fall's pool); the tall wall to 1080, the wide from 1149
  readonly property var tallWater: [55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 55, 90, 84, 84, 73, 73, 73, 79, 80]
  readonly property var wideWater: [80, 80, 73, 73, 73, 83, 320, 320, 320, 227, 148, 148, 117, 117, 117, 122, 122, 320, 320, 162, 162, 162, 182, 216, 72, 72, 65, 65, 63, 63, 57, 55, 55, 55, 55, 61, 61, 82, 82, 81, 81, 80, 80, 80, 80, 80, 79, 79]
  readonly property real leapt: 3.5
  property real dance: 0 // the school keeps to its own ways, music or not
  function leapSpot(n) {
    var x = n % 3010, tall = x < 960; x = tall ? 60 + x : 1190 + (x - 960)
    var table = tall ? tallWater : wideWater, i = Math.max(0, Math.min(table.length - 1, Math.round((x - (tall ? 15 : 1149)) / 45)))
    var near = tall ? 12.5 : 21, far = Math.max(table[i], near + 4), u = (n * 7919 % 9973) / 9973
    var y = near * Math.pow(far / near, u) // as even over the screen as over the lake: far ones are smaller, closer together
    return x + Math.min(y, 399) / 400
  }
  function leap(now, sounded) {
    var wish = [], found = []
    // Many drums throw a fish out of the water, at random: only the leap answers the music, never the school
    if (song > 0) for (var i = rings.length - 1; i >= 0; i--) {
      var age = (sounded - rings[i]) / 1000
      if (age >= 0 && age < leapt && rings[i] * 7919 % 101 < 60) wish.push([age, leapSpot(rings[i] * 104729 % 99991)])
    }
    for (var back = 0; back < 2; back++) { // and now and then, music or not
      var turn = Math.floor(now / 4000) - back, since = (now - turn * 4000 - 300 - turn * 6151 % 2800) / 1000
      if (since >= 0 && since < leapt) wish.push([since, leapSpot(turn * 7919 % 99991)])
    }
    // Four can be in the air and ringing at once. Time is cut in turns of 1.2 s and a turn takes only its
    // first leap: that never changes once seen, so none is cut short or starts halfway, and the 3.5 s a leap
    // lasts never spans more than four turns.
    var turns = {}
    for (var k = 0; k < wish.length; k++) {
      var slot = Math.floor((now - wish[k][0] * 1000) / 1200)
      if (!(slot in turns) || turns[slot][0] < wish[k][0]) turns[slot] = wish[k]
    }
    var kept = Object.keys(turns).map(function(key) { return turns[key] }).sort(function(a, b) { return a[0] - b[0] })
    for (k = 0; k < kept.length && found.length < 8; k++) found.push(kept[k][0], kept[k][1])
    while (found.length < 8) found.push(-1, 0)
    leaps = Qt.vector4d(found[0], found[1], found[2], found[3])
    leaps2 = Qt.vector4d(found[4], found[5], found[6], found[7])
  }
  function ripple(now) {
    var r = [], d = [], i
    for (i = rings.length - 1; i >= 0 && r.length < 8; i--) { var age = (now - rings[i]) / 1000; if (age >= 0) r.push(age < 4.4 ? age : -1) }
    while (r.length < 8) r.push(-1)
    rings0 = Qt.vector4d(r[0], r[1], r[2], r[3])
    rings1 = Qt.vector4d(r[4], r[5], r[6], r[7])
    for (i = notes.length - 1; i >= 0 && d.length < 12; i--) {
      var since = (now - notes[i].at) / 1000
      if (since >= 0) d.push(since < 2.4 ? since : -1, 140 + 2980 * notes[i].pitch + (notes[i].at * 7919 % 220) - 110)
    }
    while (d.length < 12) d.push(-1, 0)
    drops0 = Qt.vector4d(d[0], d[1], d[2], d[3])
    drops1 = Qt.vector4d(d[4], d[5], d[6], d[7])
    drops2 = Qt.vector4d(d[8], d[9], d[10], d[11])
    function follow(old, want) { return old + (want - old) * (want > old ? 0.34 : 0.12) }
    soft0 = Qt.vector4d(follow(soft0.x, low.x), follow(soft0.y, low.y), follow(soft0.z, low.z), follow(soft0.w, low.w))
    soft1 = Qt.vector4d(follow(soft1.x, high.x), follow(soft1.y, high.y), follow(soft1.z, high.z), follow(soft1.w, high.w))
  }
  function swings(age, hertz, damping) { return Math.exp(-age * damping) * Math.sin(age * hertz * 2 * Math.PI) }
  property real kick: 0  // the last drum, dying away
  property real snap: 0  // the same for the sharp sounds
  property real turn: 0  // a throw of the dice for each drum
  property real spark: 0 // and for each sharp sound
  property real loud: 0
  property real voice: 0 // how hard is being sung, against the last seconds
  property real calm: 0.3
  property real mouth: wall.singing ? 1 : 0 // open behind the line that is sung
  property real tall: wall.sungHeight / 2
  Behavior on tall { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }
  Behavior on mouth { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
  property var bands: [0, 0, 0, 0, 0, 0, 0, 0]
  // What sounds in the room at `now`: between the two frames around it, so
  // nothing has to be smoothed and nothing comes late.
  function sense(now) {
    while (heard.length > 1 && heard[1].at <= now) heard.shift()
    var a = heard[0], b = heard[1], next = []
    var live = a && a.at <= now && now - a.at < 300
    var part = live && b ? (now - a.at) / Math.max(1, b.at - a.at) : 0
    for (var i = 0; i < 8; i++) next.push(!live ? bands[i] * 0.9 : (a.beat[i] + (b ? (b.beat[i] - a.beat[i]) * part : 0)) / 100)
    bands = next
    low = Qt.vector4d(next[0], next[1], next[2], next[3])
    high = Qt.vector4d(next[4], next[5], next[6], next[7])
  }
  function pound(now) {
    var ages = [-1, -1, -1, -1], at = [0, 0, 0, 0], slot = 0, punch = 0, i, age
    for (i = hits.length - 1; i >= 0 && slot < 4; i--) {
      age = (now - hits[i].at) / 1000
      if (age < 0) continue
      if (slot === 0) {
        punch = hits[i].power * Math.exp(-age * 6)
        turn = (hits[i].at * 104729 % 9973) / 9973
      }
      if (age < 2) { ages[slot] = age; at[slot] = hits[i].x }
      slot++
    }
    waves = Qt.vector4d(ages[0], ages[1], ages[2], ages[3])
    strikes = Qt.vector4d(at[0], at[1], at[2], at[3])
    kick = punch
    var lifted = [0, 0, 0, 0]
    for (i = 0; i < hits.length; i++) {
      age = (now - hits[i].at) / 1000
      if (age < 0 || age > 2) continue
      lifted[0] += swings(age, 2.53, 5.2)
      lifted[1] += swings(age, 2.31, 5.2)
      lifted[2] += swings(age, 1.9, 5.2)
      lifted[3] += swings(age, 2.7, 4.6)
    }
    drum = Qt.vector4d(lifted[0], lifted[1], lifted[2], lifted[3])
    var strings = [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]], lamps = [[], [], []]
    for (i = notes.length - 1; i >= 0; i--) {
      age = (now - notes[i].at) / 1000
      if (age < 0 || age > 2) continue
      var pitch = notes[i].pitch, third = Math.min(2, Math.floor(pitch * 3)), shape = strings[third]
      // A higher note has it swing in shorter waves, and faster
      shape[0] += 0.74 * Math.max(0, 1 - pitch * 2) * swings(age, 4.6, 3.4)
      shape[1] += 0.74 * (1 - Math.abs(pitch * 2 - 1)) * swings(age, 6.0, 3.4)
      shape[2] += 0.74 * Math.max(0, pitch * 2 - 1) * swings(age, 7.4, 3.4)
      shape[3] += 0.18 * swings(age, 11.3, 6.5)
      if (lamps[third].length < 4) lamps[third].push((1 - Math.exp(-age * 45)) * Math.exp(-age * 3), pitch)
    }
    string0 = Qt.vector4d(strings[0][0], strings[0][1], strings[0][2], strings[0][3])
    string1 = Qt.vector4d(strings[1][0], strings[1][1], strings[1][2], strings[1][3])
    string2 = Qt.vector4d(strings[2][0], strings[2][1], strings[2][2], strings[2][3])
    lamps = lamps.map(function(s) { return Qt.vector4d(s[0] || 0, s[1] || 0, s[2] || 0, s[3] || 0) })
    lamp0 = lamps[0]
    lamp1 = lamps[1]
    lamp2 = lamps[2]
    var fold = [0, 0, 0, 0]
    for (i = clapped.length - 1, slot = 0; i >= 0 && slot < 2; i--) {
      age = (now - clapped[i].at) / 1000
      if (age < 0) continue
      if (age < 2) { fold[slot * 2] = 2.3 * swings(age, 2.1, 4.4); fold[slot * 2 + 1] = clapped[i].x }
      slot++
    }
    claps = Qt.vector4d(fold[0], fold[1], fold[2], fold[3])
    while (sharps.length && sharps[0].at <= now) { sharp = sharps.shift(); spark = sharp.at * 7919 % 997 }
    // Followed, not set: a light ribbon has some weight too.
    age = (now - sharp.at) / 1000
    var ring = age < 0 || age > 2 ? 0 : sharp.power * Math.exp(-age * 7)
    snap += (ring - snap) * (ring > snap ? 0.62 : 0.5)
    var sung = (bands[3] + bands[4] + bands[5]) / 3
    calm += (sung - calm) * 0.02
    var want = Math.max(0, Math.min(1, (sung - calm * 0.5) / Math.max(0.12, calm) * 0.7))
    voice += (want - voice) * (want > voice ? 0.8 : 0.35)
    loud += (Math.max(bands[1], bands[2], bands[3], bands[4]) - loud) * 0.12
  }

  Process {
    readonly property bool wanted: !world.wall.side && world.wall.musicActive && world.wall.playerIsPlaying && world.wall.shown
    running: wanted && !deaf.running
    onExited: if (wanted) deaf.restart() // the sound server was started anew
    command: [world.wall.helper, "ear", world.wall.playerBus]
    stdout: SplitParser {
      onRead: function(line) {
        try { var told = JSON.parse(line) } catch (error) { return }
        if (told.beat) {
          world.hear(told)
          world.wall.send({ beats: [told], began: world.wall.began, delay: Math.round(world.delay + world.wall.conf.sync) })
        } else if (told.began) world.wall.settle(told.began)
        else if (told.delay !== undefined) world.delay = told.delay
      }
    }
  }

  Timer { id: deaf; interval: 1000 }

  function tick() {
    var now = wall.now()
    t = (now % 3600000) / 1000
    var since = (now - latest.at) / 1000
    news = Qt.vector4d(latest.x, lineY, since < 5 ? since : -1, latest.kind)
    if (!wall.side) wall.advance()
    if (wall.look === "mercury") leap(now, now - lag)
    if (song > 0) {
      place()
      sense(now - lag)
      if (wall.lively && !(wall.painter && wall.painter.up)) pound(now - lag)
      if (wall.look === "mercury") ripple(now - lag)
    }
  }
  Timer {
    // Quick while something crosses the screens, calm in between
    readonly property bool crossing: world.wall.lively || (world.wall.job !== null && world.song === 0) || world.wave || world.news.z >= 0 || (world.bond > 0 && world.bond < 1) || (world.bond === 1 && world.song === 0 && world.pulse >= 0)
    interval: Math.round(1000 / (crossing ? world.wall.conf.fast : world.wall.conf.fps)); repeat: true; triggeredOnStart: true
    running: world.running && Style.duration(100) > 0
    onTriggered: world.tick()
  }
}

import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// The wall while the owner plays on the other computer: a small world of 180 x 320 points, six pixels
// each, on this one tall monitor. The edge towards acephos has torn open into a portal, bugs leak out of
// it, and a tiny Ace keeps the wall safe until its player is back. All that the wall says stays readable:
// the time stands in the sky, the chats are quests below the ground, the readings are bars.
//
// `phase`: off, tear (about to leave), in (ten wild seconds), on (quiet), out (the way home).
Item {
  id: arcade
  property var wall: null
  property var world: wall ? wall.world : null
  property var game: ({})        // what ~/.local/state/duo/game.json says
  property var plain: null       // the wall as it is without this, for the change-over
  property var cover: null       // the song's light, as everywhere
  property real tint: 0
  property date now: new Date()
  readonly property int dot: 6
  readonly property real ground: 182
  readonly property color cream: "#fff6e0"
  readonly property color gold: "#ffc94f"
  readonly property color dusk: "#8d7fc4"
  readonly property color lilac: "#b7a5f2"
  readonly property color cyan: "#62e4ff"
  readonly property color rose: "#ff4d7d"

  FontLoader { id: pixels; source: Qt.resolvedUrl("fonts/Jersey10.ttf") }

  // ---------------------------------------------------------------- the four acts
  property string phase: "off"
  property real since: 0 // seconds into the phase
  readonly property bool turning: phase === "tear" || k < 1
  readonly property bool shown: phase !== "off"
  // Told a moment later: it is unloaded when it is no longer shown, and must not be in the middle of a step then
  function tell() { if (wall) { wall.gameShown = shown; wall.gameFull = shown && !turning } }
  onShownChanged: Qt.callLater(tell)
  onTurningChanged: Qt.callLater(tell)
  Component.onDestruction: if (wall) { wall.gameShown = false; wall.gameFull = false }
  property real k: 0     // how far the pixels have spread
  property real open: 0
  property real rush: 0
  property real flash: 0
  property real shake: 0
  property bool dropped: false // the digits have landed
  readonly property string where: game.state || "home"
  readonly property bool lost: game.pc === "off" && where === "gaming"
  property real lostness: lost ? 1 : 0
  Behavior on lostness { NumberAnimation { duration: Style.duration(1600) } }

  property bool ready: false
  onWhereChanged: if (ready) turn(false)
  Component.onCompleted: { setDigits(); turn(true); ready = true }
  function enter(name) { phase = name; since = 0; last = 0 }
  function turn(first) {
    if (where === "gaming") {
      if (phase === "in" || phase === "on") return
      // Started anew in the middle of it: no entrance, everything is where it belongs
      if (first && Date.now() / 1000 - (game.began || game.since) > 8) { enter("on"); k = 1; open = 1; settle() }
      else { reset(); enter("in") }
    } else if (where === "leaving" || where === "waiting") {
      if (phase === "off" || phase === "out") { enter("tear"); k = 0 }
    } else if (phase === "in" || phase === "on") { enter("out"); farewell() }
    else if (phase === "tear") enter("close")
  }

  function ease(x) { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x) }
  function bounce(x) { // how far above its place a thing is that falls and bounces, 1 at the start
    if (x <= 0) return 1
    if (x < 0.36) return 1 - Math.pow(x / 0.36, 2)
    if (x < 0.72) return 0.16 * (1 - Math.pow((x - 0.54) / 0.18, 2))
    if (x < 1) return 0.04 * (1 - Math.pow((x - 0.86) / 0.14, 2))
    return 0
  }
  function act(dt) {
    var s = since += dt
    if (phase === "tear") {
      var goal = where === "waiting" ? 0.13 + 0.02 * Math.sin(s * 2) : 0.24 + 0.36 * ease(s / 9)
      open += (goal - open) * Math.min(1, dt * 2.4)
    } else if (phase === "close") {
      open -= dt * 0.9
      if (open <= 0) { open = 0; enter("off") }
    } else if (phase === "in") {
      k = Math.max(k, ease((s - 0.25) / 3.4))
      open = s < 0.5 ? open + (1.55 - open) * Math.min(1, dt * 9) : 1 + 0.5 * Math.exp(-(s - 0.5) * 0.9) * (0.75 + 0.25 * Math.sin(s * 9))
      rush = s < 0.3 ? s / 0.3 : 1 - ease((s - 3.5) / 5.5)
      flash = Math.max(0, 0.85 - s * 2.6)
      var land = 0, d = [0, 0, 0, 0]
      for (var i = 0; i < 4; i++) {
        var x = (s - 1.7 - i * 0.32) / 1.15
        d[i] = Math.round(150 * bounce(x))
        if (x > 0.36) land += Math.max(0, 1 - (x - 0.36) * 5)
      }
      drop = Qt.vector4d(d[0], d[1], d[2], d[3])
      shake = Math.max(s < 1.1 ? 1 - s / 1.1 : 0, Math.min(0.7, land))
      if (s > 3.3 && !born) { born = true; hero.x = 150; hero.y = 104; hop(88, ground, 40, 1.05); puff(150, 104, 0) }
      if (s > 4.35 && !cheered) { cheered = true; hero.mood = "cheer"; hero.wait = 1.5; puff(88, ground - 6, 1); shout(tr("playerOne"), 2.9) }
      if (s > 6.4 && raid < 3 && s > 6.4 + raid * 0.7) { raid++; spawn(raid === 2) }
      if (s > 10) { rush = 0; shake = 0; settle(); enter("on") }
    } else if (phase === "on") {
      open += (1 - open) * Math.min(1, dt * 2)
    } else if (phase === "out") {
      rush = s < 3.4 ? ease(s / 1.2) * 0.8 : 0.8 * (1 - ease((s - 3.4) / 1.6))
      open = s < 2.9 ? 1 + 0.25 * ease(s / 2) : Math.max(0, 1.25 * (1 - ease((s - 4.6) / 1.5)))
      shake = s > 2.6 && s < 3.5 ? 1 - (s - 2.6) / 0.9 : 0
      flash = s > 2.55 && s < 2.9 ? 0.7 - (s - 2.55) * 2 : 0
      if (s > 2.5) { var up = Math.round(170 * ease((s - 2.5) / 1.3)); drop = Qt.vector4d(up, up, up, up) }
      k = 1 - ease((s - 2.8) / 3.2)
      if (s > 6.2) { open = 0; k = 0; enter("off") }
    }
  }
  property bool born: true
  property bool cheered: true
  property int raid: 3
  function reset() { born = false; cheered = false; raid = 0; k = 0; bugs = []; coins = []; hero.x = -40; hero.mood = "away"; hero.jump = null; drop = Qt.vector4d(170, 170, 170, 170) }
  function settle() { drop = Qt.vector4d(0, 0, 0, 0); born = true; cheered = true; raid = 3; if (hero.x < 0) { hero.x = 60; hero.y = ground; hero.mood = "run" } }
  function farewell() { bugs.forEach(function(b) { puff(b.x, b.y - 4, 1) }); bugs = []; whale = -100; hero.mood = "home"; shout(tr("welcomeBack"), 3) }

  // ---------------------------------------------------------------- the time
  property vector4d digits: Qt.vector4d(0, 0, 0, 0)
  property vector4d drop: Qt.vector4d(0, 0, 0, 0)
  property vector4d changed: Qt.vector4d(0, 0, 0, 0) // which of them hop now
  property real hopped: 9
  function setDigits() {
    var s = Qt.formatTime(now, "HHmm"), n = [+s[0], +s[1], +s[2], +s[3]]
    changed = Qt.vector4d(n[0] !== digits.x ? 1 : 0, n[1] !== digits.y ? 1 : 0, n[2] !== digits.z ? 1 : 0, n[3] !== digits.w ? 1 : 0)
    digits = Qt.vector4d(n[0], n[1], n[2], n[3])
    hopped = 0
  }
  onNowChanged: setDigits()

  // ---------------------------------------------------------------- the hero and what leaks out
  property int level: 1
  property real earned: 0 // towards the next level
  readonly property int perLevel: 600 // seconds
  property int played: 0
  function count() {
    var began = game.began || game.since || 0
    played = began > 0 ? Math.max(0, Math.floor(Date.now() / 1000 - began)) : 0
    var was = level
    level = 1 + Math.floor(played / perLevel)
    earned = (played % perLevel) / perLevel
    if (level > was && phase === "on") { hero.mood = "cheer"; hero.wait = 2.4; puff(hero.x, hero.y - 10, 0); puff(hero.x - 8, hero.y - 18, 1); puff(hero.x + 8, hero.y - 18, 2); shout(tr("levelUp"), 2.6) }
  }
  Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: arcade.phase === "on" || arcade.phase === "in"; onTriggered: arcade.count() }

  property var hero: ({ x: 60, y: 182, dir: 1, mood: "run", wait: 0, t: 0, jump: null, plan: [] })
  property var bugs: []   // { x, y, kind, size, hp, vy, hurt }
  property var coins: []  // { x, y, t }
  property vector4d burst0: Qt.vector4d(0, 0, -1, 0)
  property vector4d burst1: Qt.vector4d(0, 0, -1, 0)
  property vector4d burst2: Qt.vector4d(0, 0, -1, 0)
  property real whale: -100
  property real shower: 0
  property real nextBug: 4
  property real nextTreat: 50
  property int treat: Math.floor(Math.random() * 4)
  function rnd(a, b) { return a + Math.random() * (b - a) }
  function puff(x, y, which) { var v = Qt.vector4d(x, y, 0, Math.floor(Math.random() * 900)); if (which === 0) burst0 = v; else if (which === 1) burst1 = v; else burst2 = v }
  function aged(b, dt) { return b.z < 0 ? b : b.z > 1.1 ? Qt.vector4d(0, 0, -1, 0) : Qt.vector4d(b.x, b.y, b.z + dt, b.w) }
  function hop(x, y, high, time) { hero.jump = { x0: hero.x, y0: hero.y, x1: x, y1: y, high: high, time: time, t: 0 }; if (x !== hero.x) hero.dir = x > hero.x ? 1 : -1 }
  function spawn(flying, boss) {
    bugs.push({ x: 150, y: flying ? 140 : 128, kind: flying ? 15 : Math.random() < 0.5 ? 11 : 13, size: boss ? 2 : 1, hp: boss ? 4 : 1, vy: -26, hurt: 0, flying: !!flying, t: rnd(0, 6), v: boss ? 7 : rnd(8, 15) })
  }

  function live(dt) {
    var h = hero
    h.t += dt
    // --- what comes and goes
    if (phase === "on") {
      if ((nextBug -= dt) < 0) { nextBug = lost ? rnd(40, 80) : rnd(7, 19); if (bugs.length < 3 && !lost) spawn(Math.random() < 0.3) }
      if ((nextTreat -= dt) < 0) {
        nextTreat = rnd(100, 220)
        treat = (treat + 1) % 4
        if (treat === 0) whale = -60
        else if (treat === 1) shower = 0.001
        else if (treat === 2) { if (!h.jump && h.mood !== "sit") h.plan = ["climb"] }
        else if (!lost) spawn(false, true)
      }
    }
    if (whale > -90) { whale += dt * 7.5; if (whale > 186) whale = -100 }
    if (shower > 0) { shower += dt / 9; if (shower >= 1) shower = 0 }

    // --- bugs crawl to the left, flying ones bob
    for (var i = bugs.length - 1; i >= 0; i--) {
      var b = bugs[i]
      b.t += dt
      if (b.hurt > 0) { b.hurt -= dt; b.x += dt * 34; continue }
      if (b.flying) { b.x -= dt * b.v; b.y = 158 + 7 * Math.sin(b.t * 2.1) }
      else {
        b.vy += 240 * dt; b.y += b.vy * dt
        if (b.y >= ground) { b.y = ground; b.vy = 0; b.x -= dt * b.v } else b.x -= dt * 22
      }
      if (b.x < -20) bugs.splice(i, 1)
    }
    for (i = coins.length - 1; i >= 0; i--) { coins[i].t += dt; if (coins[i].t > 0.75) coins.splice(i, 1) }

    // --- the hero
    if (h.jump) {
      var j = h.jump, p = Math.min(1, (j.t += dt) / j.time)
      h.x = j.x0 + (j.x1 - j.x0) * p
      h.y = j.y0 + (j.y1 - j.y0) * p - j.high * 4 * p * (1 - p)
      if (p >= 1) { h.jump = null; h.x = j.x1; h.y = j.y1; if (j.then) j.then() }
    } else if (h.mood === "home") {
      if (h.y < ground) hop(Math.min(112, h.x + 40), ground, 12, 0.7)
      else if (h.x < 116) { h.dir = 1; h.x += dt * Math.max(74, (116 - h.x) / Math.max(0.1, 1.7 - since)) }
      else { hop(162, 112, 34, 0.62); h.jump.then = function() { arcade.puff(160, 108, 0); arcade.puff(160, 100, 2); h.mood = "away"; h.x = -40 } }
    } else if (h.mood === "cheer") { if ((h.wait -= dt) < 0) h.mood = "run" }
    else if (h.mood === "slash") {
      if ((h.wait -= dt) < 0) h.mood = "run"
      else if (h.wait < 0.2 && h.prey) {
        var prey = h.prey; h.prey = null
        if (--prey.hp > 0) { prey.hurt = 0.34; puff(prey.x, prey.y - 12, 2); hop(h.x - 14, ground, 10, 0.4) }
        else {
          puff(prey.x, prey.y - 5, prey.kind === 11 ? 0 : 1)
          coins.push({ x: prey.x, y: prey.y - 6, t: 0 })
          if (prey.size > 1) { puff(prey.x - 8, prey.y - 14, 2); puff(prey.x + 8, prey.y - 14, 1); h.mood = "cheer"; h.wait = 1.8 }
          bugs.splice(bugs.indexOf(prey), 1)
        }
      }
    } else if (h.mood === "sit") {
      if ((h.wait -= dt) < 0) { h.mood = "run"; hop(96, ground, 14, 1.1); h.jump.then = function() { arcade.puff(96, arcade.ground - 2, 1) } }
    } else if (h.mood === "stand") {
      if ((h.wait -= dt) < 0) { h.mood = "run"; if (Math.random() < 0.6) h.dir = -h.dir }
      if (bugs.some(function(b) { return Math.abs(b.x - h.x) < 46 && b.y > 140 })) h.mood = "run"
    } else if (h.mood === "run") {
      if (h.plan[0] === "climb") { // up onto the clock in three leaps, on nothing but air
        if (Math.abs(h.x - 100) > 2) { h.dir = h.x < 100 ? 1 : -1; h.x += h.dir * dt * 34; return }
        h.plan = []
        hop(90, 134, 12, 0.42)
        h.jump.then = function() { arcade.puff(90, 136, 2); arcade.hop(104, 82, 12, 0.42); h.jump.then = function() { arcade.puff(104, 84, 0); arcade.hop(50 + arcade.peak[arcade.digits.y], 26, 14, 0.55); h.jump.then = function() { h.mood = "sit"; h.wait = arcade.rnd(26, 48); h.dir = 1 } } }
        return
      }
      var near = null
      for (i = 0; i < bugs.length; i++) if (!near || Math.abs(bugs[i].x - h.x) < Math.abs(near.x - h.x)) near = bugs[i]
      if (near && near.x > 4 && near.x < 146 && Math.abs(near.x - h.x) < 80 && near.hurt <= 0 && (near.flying || near.y > ground - 3)) {
        h.dir = near.x > h.x ? 1 : -1
        var gap = Math.abs(near.x - h.x)
        if (near.flying) {
          if (gap < 20) { h.mood = "slash"; h.wait = 0.42; h.prey = near; hop(h.x + h.dir * 8, ground, 15, 0.52); return }
        } else if (gap < 13 + 7 * near.size) { h.mood = "slash"; h.wait = 0.34; h.prey = near; return }
      }
      h.x += h.dir * dt * (near ? 38 : 25)
      if (h.x > 142) h.dir = -1
      if (h.x < 12) h.dir = 1
      if (Math.random() < dt * 0.11) { h.mood = "stand"; h.wait = rnd(1.6, 5) }
      else if (Math.random() < dt * 0.14 && h.x > 30 && h.x < 124) hop(h.x + h.dir * 20, ground, rnd(13, 24), 0.7)
      else if (world.song > 0.5 && world.kick > 0.85 && Math.random() < 0.10 && h.x > 24 && h.x < 128) hop(h.x + h.dir * 10, ground, 11, 0.42)
    }
  }

  readonly property var peak: [15, 15, 15, 12, 21, 15, 18, 15, 15, 15] // the middle of each digit's top
  function heroCell() {
    var h = hero, n
    if (h.mood === "away") return -1
    if (h.mood === "slash") n = h.wait > 0.2 ? 8 : 9
    else if (h.jump) n = phase === "in" && h.x > 96 ? [4, 1, 4, 3][Math.floor(h.t * 14) % 4] : 4
    else if (h.mood === "cheer") n = 10
    else if (h.mood === "sit") n = 7
    else if (h.mood === "stand") n = h.t % 3.1 < 0.16 ? 6 : 5
    else n = Math.floor(h.t * 9) % 4
    return n + (h.dir < 0 ? 100 : 0)
  }
  property matrix4x4 who0
  property matrix4x4 who1
  function place() {
    var f = [], h = hero, c = heroCell()
    f.push(c < 0 ? [0, 0, 0, 0] : [h.x, h.y, c, 1])
    f.push(c >= 0 && level >= 6 ? [h.x + (h.dir < 0 ? 1 : -1), h.y - 16 - (c % 100 === 1 || c % 100 === 3 || c % 100 === 4 ? 1 : 0) + (c % 100 === 7 ? 1 : 0), 22, 1] : [0, 0, 0, 0])
    for (var i = 0; i < 3; i++) { var b = bugs[i]; f.push(b ? [b.x, b.y, b.kind + Math.floor(b.t * (b.flying ? 12 : 6)) % 2 + (b.hurt > 0 ? 0 : 100), b.size] : [0, 0, 0, 0]) }
    for (i = 0; i < 2; i++) { var o = coins[i]; f.push(o ? [o.x, o.y - 26 * Math.sin(Math.min(1, o.t / 0.6) * 1.5), 17 + [0, 1, 2, 1][Math.floor(o.t * 16) % 4], 1] : [0, 0, 0, 0]) }
    f.push(h.mood === "sit" && !h.jump ? [14 + peak[digits.x], 26, 20 + Math.floor(h.t * 7) % 2, 1] : [0, 0, 0, 0])
    who0 = Qt.matrix4x4(f[0][0], f[1][0], f[2][0], f[3][0], f[0][1], f[1][1], f[2][1], f[3][1], f[0][2], f[1][2], f[2][2], f[3][2], f[0][3], f[1][3], f[2][3], f[3][3])
    who1 = Qt.matrix4x4(f[4][0], f[5][0], f[6][0], f[7][0], f[4][1], f[5][1], f[6][1], f[7][1], f[4][2], f[5][2], f[6][2], f[7][2], f[4][3], f[5][3], f[6][3], f[7][3])
  }

  property real jobPart: 0
  function build() { // as JobLine has it: slower before the end when it takes longer than usual
    var job = wall.job, part = job && job.expect > 0 ? Math.max(0, wall.now() - job.began) / job.expect : 0
    jobPart = part < 0.85 ? part : 0.85 + 0.13 * (1 - Math.exp(-(part - 0.85) / 0.35))
  }
  property real last: 0
  property real t: 0
  function step() {
    if (phase === "off") return
    var at = Date.now() / 1000, dt = last > 0 ? Math.min(0.1, at - last) : 0.016
    last = at
    t = world.t
    act(dt)
    if (phase === "off") return
    if (wall.job) build()
    if (hopped < 1.2) {
      hopped += dt
      var y = Math.round(9 * Math.max(0, Math.sin(Math.min(1, hopped / 0.42) * Math.PI)))
      if (phase === "on") drop = Qt.vector4d(changed.x * y, changed.y * y, changed.z * y, changed.w * y)
    }
    if (phase !== "tear" && phase !== "close") live(dt)
    burst0 = aged(burst0, dt); burst1 = aged(burst1, dt); burst2 = aged(burst2, dt)
    place()
    if (shouting > 0) shouting -= dt
  }
  Connections { target: arcade.world; enabled: arcade.shown; function onTChanged() { arcade.step() } }

  // ---------------------------------------------------------------- the picture
  Image { id: sheet; source: Qt.resolvedUrl("scene/arcade.png"); smooth: false; visible: false }
  ShaderEffect {
    id: low
    width: 180; height: 320
    visible: arcade.shown
    blending: false
    property real t: arcade.t
    property real song: arcade.world.song
    property real tint: arcade.tint
    property real kick: arcade.world.kick
    property real snap: arcade.world.snap
    property real voice: arcade.world.voice
    property real loud: arcade.world.loud
    property real open: arcade.open
    property real rush: arcade.rush
    property real flash: arcade.flash
    property real shake: arcade.shake
    property real job: arcade.along
    property real alarm: arcade.world.alarm
    property real lost: arcade.lostness
    property real whale: arcade.whale
    property real shower: arcade.shower
    property real level: arcade.level
    property real clock: arcade.wall.musicActive ? 0 : 1
    property vector4d low: arcade.world.low
    property vector4d high: arcade.world.high
    property vector4d digits: arcade.digits
    property vector4d drop: arcade.drop
    property matrix4x4 who0: arcade.who0
    property matrix4x4 who1: arcade.who1
    property vector4d burst0: arcade.burst0
    property vector4d burst1: arcade.burst1
    property vector4d burst2: arcade.burst2
    property var art: sheet
    property var cover: arcade.cover
    fragmentShader: Qt.resolvedUrl("shaders/arcade.frag.qsb")
  }
  ShaderEffectSource {
    id: points
    sourceItem: low
    textureSize: Qt.size(180, 320)
    hideSource: true; mipmap: true; smooth: true; visible: false
    width: 180; height: 320
  }
  ShaderEffectSource {
    id: before
    sourceItem: arcade.turning && arcade.shown ? arcade.plain : null
    hideSource: true; visible: false
    width: 1080; height: 1920
  }
  component Glass: ShaderEffect {
    anchors.fill: parent
    blending: false
    property var scene: points
  }
  Glass { visible: arcade.shown && !arcade.turning; fragmentShader: Qt.resolvedUrl("shaders/arcade_out.frag.qsb") }
  Glass { visible: arcade.shown && arcade.turning; property var plain: before; property real t: arcade.t; property real open: arcade.open; property real k: arcade.k; fragmentShader: Qt.resolvedUrl("shaders/arcade_turn.frag.qsb") }

  // ---------------------------------------------------------------- the words
  function tr(key) { return wall.t(key) }
  function long(seconds) {
    var n = Commons.I18n.formatNumber, minutes = Math.floor(seconds / 60)
    return minutes < 60 ? wall.elapsed(minutes) : tr("hours").arg(n(Math.floor(minutes / 60))).arg(n(minutes % 60))
  }
  component Words: Text {
    property int dots: 3 // screen pixels to a dot of the letters
    textFormat: Text.PlainText
    font.family: pixels.font.family
    font.pixelSize: Math.round(dots * 1400 / 75)
    color: arcade.cream
    elide: Text.ElideRight
    maximumLineCount: 1
    lineHeightMode: Text.FixedHeight; lineHeight: 16 * dots
    renderType: Text.NativeRendering
  }
  component Shaded: Item { // words in the sky, with a hard shadow
    property alias text: front.text
    property alias color: front.color
    property alias dots: front.dots
    property alias lines: front.maximumLineCount
    property alias align: front.horizontalAlignment
    implicitWidth: front.implicitWidth
    implicitHeight: front.implicitHeight
    Words { x: dots; y: dots; width: parent.width; text: front.text; dots: front.dots; color: "#0b0620"; maximumLineCount: front.maximumLineCount; wrapMode: front.wrapMode; horizontalAlignment: front.horizontalAlignment }
    Words { id: front; width: parent.width; wrapMode: maximumLineCount > 1 ? Text.Wrap : Text.NoWrap }
  }

  // Said large for a moment: PLAYER ONE, LEVEL UP
  property string shouted: ""
  property real shouting: 0
  property real shoutFor: 1
  function shout(text, time) { shouted = text; shouting = time; shoutFor = time }
  Shaded {
    readonly property real age: arcade.shoutFor - arcade.shouting
    visible: arcade.shouting > 0 && !(arcade.shouting < 0.5 && Math.floor(arcade.shouting * 12) % 2 === 0)
    dots: 8
    text: arcade.shouted
    color: Math.floor(age * 10) % 6 < 1 && age < 1 ? "#ffffff" : arcade.gold
    x: 72; width: 936
    y: 846 - 6 * Math.round(26 * Math.pow(Math.max(0, 1 - age / 0.28), 2))
  }

  property bool music: wall.musicActive
  readonly property bool speaks: music && wall.hasLyrics && wall.activeLineIndex >= 0
  readonly property real along: music ? (wall.trackLengthMs > 0 ? wall.livePosMs / wall.trackLengthMs : -1) : wall.job ? jobPart : -1
  readonly property real words: phase === "in" ? ease((since - 3.2) / 1.2) : phase === "on" ? 1 : phase === "out" ? 1 - ease((since - 2.3) / 0.5) : 0

  Item {
    anchors.fill: parent
    opacity: arcade.words
    visible: opacity > 0.01

    // Below the clock: the day, or what this computer is building
    Column {
      visible: !arcade.music && arcade.shouting <= 0
      x: 84; y: 738; width: 470
      Shaded { width: parent.width; lines: 2; text: arcade.wall.job ? arcade.wall.said(arcade.wall.job) : arcade.wall.failed ? arcade.tr("failed").arg(arcade.wall.failed) : arcade.now.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd\nd MMMM"); color: arcade.wall.job ? arcade.gold : arcade.wall.failed ? arcade.rose : arcade.cream }
      Shaded { width: parent.width; visible: text !== ""; text: arcade.wall.feed.weather.temp || ""; color: arcade.cyan }
    }

    // A song: its cover in 66 dots, its name, and the time
    Item {
      visible: arcade.music
      anchors.fill: parent
      Rectangle { x: 78; y: 78; width: 408; height: 408; color: "#0b0620"; border { width: 6; color: arcade.cream } }
      Image {
        x: 84; y: 84; width: 396; height: 396
        source: arcade.wall.displayArtUrl
        sourceSize: Qt.size(66, 66); fillMode: Image.PreserveAspectCrop
        smooth: false; asynchronous: true
      }
      Shaded { x: 84; y: 506; width: 430; lines: 2; text: arcade.wall.trackTitle; color: arcade.gold; id: songName }
      Shaded { x: 84; y: 506 + songName.implicitHeight; width: 430; text: arcade.wall.trackArtist; color: arcade.lilac }
      Shaded { x: 84; y: 506 + songName.implicitHeight + 62; dots: 6; text: Qt.formatTime(arcade.now, "HH:mm"); width: 430 }
    }
    // The words of the song, said in a box as in any good story
    Box {
      x: 60; width: 960; y: 966 - height; height: verse.height + 72
      visible: arcade.speaks
      Flow {
        id: verse
        x: 42; y: 36; width: parent.width - 84
        spacing: 0
        readonly property var line: arcade.speaks ? arcade.wall.lyricsLines[arcade.wall.activeLineIndex] : null
        readonly property var parts: line ? arcade.timed(line, arcade.wall.lyricsLines[arcade.wall.activeLineIndex + 1]) : []
        Repeater {
          model: verse.parts
          Words {
            required property var modelData
            dots: 4
            text: modelData.text
            color: modelData.at <= arcade.wall.livePosMs + 40 ? arcade.gold : "#8d7fc4"
          }
        }
      }
    }

    // ------------------------------------------------ below the ground
    Row { // the level and how far it is to the next
      x: 84; y: 1128; height: 48; spacing: 24
      Words { id: levelText; text: arcade.tr("level").arg(Commons.I18n.formatNumber(arcade.level)); color: arcade.gold }
      Bar { id: xp; cells: 22; value: arcade.earned; fill: arcade.gold; anchors.verticalCenter: levelText.verticalCenter; width: 912 - levelText.width - playedText.width - 48 }
      Words { id: playedText; text: arcade.lost ? arcade.tr("gameOff").arg(arcade.wall.conf.peerName || "?") : arcade.played < 60 ? arcade.tr("gameOn") : arcade.tr("gaming").arg(arcade.long(arcade.played)); color: arcade.lost ? arcade.rose : arcade.cream }
    }

    Column { // the chats are quests
      id: quests
      x: 84; y: 1200; width: 912
      spacing: 14
      readonly property var all: arcade.wall.feed.agents.active
      // As many as there is room for above the readings, and then as many lines
      readonly property real free: readings.y - y - 6 - (noteBox.visible ? noteBox.height + spacing : 0)
      readonly property int room: Math.max(1, Math.min(3, Math.floor((free + spacing) / (96 + spacing))))
      readonly property int shown: Math.min(room, all.length)
      readonly property int lines: Math.max(1, Math.min(4, 1 + Math.floor((free + spacing - shown * (96 + spacing)) / 48 / Math.max(1, shown))))
      readonly property int hidden: arcade.wall.feed.agents.total - Math.min(room, all.length)
      Repeater {
        model: ScriptModel { values: arcade.wall.rows(quests.all.slice(0, quests.room)) }
        Column {
          id: quest
          required property string modelData
          required property int index
          readonly property var about: JSON.parse(modelData)[1]
          readonly property int minutes: Math.max(0, Math.floor((arcade.now - new Date(about.started)) / 60000))
          width: quests.width
          Item {
            width: parent.width; height: 48
            Words { id: mark; text: quest.about.waiting ? "!" : ">"; color: quest.about.waiting ? arcade.rose : arcade.cyan; width: 30 }
            Words { x: 30; width: parent.width - 30 - age.width - 24; text: quest.about.title; color: arcade.lilac }
            Words { id: age; anchors.right: parent.right; text: (quest.about.waiting ? arcade.tr("needsYou") : arcade.wall.elapsed(quest.minutes)) + (quests.hidden > 0 && quest.index === quests.shown - 1 ? "  " + arcade.wall.tn("more", quests.hidden) : ""); color: quest.about.waiting ? arcade.rose : arcade.lilac }
          }
          Words {
            x: 30; width: parent.width - 30
            text: quest.about.steps[0] || arcade.tr("starting")
            wrapMode: Text.Wrap; maximumLineCount: quests.lines
          }
        }
      }
      Column {
        visible: quests.all.length === 0
        Words { text: arcade.tr("questsNone") }
        Words { text: arcade.tr("readyHint"); color: arcade.lilac }
      }
      Box {
        id: noteBox
        visible: !!arcade.wall.note
        width: parent.width; height: noteText.implicitHeight + 42
        Words { id: noteText; x: 36; y: 21; width: parent.width - 72; text: arcade.wall.note || ""; color: arcade.gold; wrapMode: Text.Wrap; maximumLineCount: 3 }
      }
    }

    Column { // the readings as bars
      id: readings
      x: 84; width: 912
      anchors.bottom: parent.bottom; anchors.bottomMargin: 54
      spacing: 6
      Row { spacing: 0; opacity: noteBox.visible ? 0 : 1; bottomPadding: 14; Repeater { model: 38; Rectangle { required property int index; width: 24; height: 6; color: index % 2 ? "transparent" : "#3a2b78" } } }
      Column { // the plans are the party: what is left of the session is its strength, of the week its magic
        visible: arcade.members.length > 0
        bottomPadding: 12
        Item {
          width: 912; height: 30
          Words { x: 264; dots: 2; text: arcade.tr("session"); color: arcade.dusk }
          Words { x: 600; dots: 2; text: arcade.tr("weekly"); color: arcade.dusk }
        }
        Repeater {
          model: ScriptModel { values: arcade.wall.rows(arcade.members) }
          Item {
            id: member
            required property string modelData
            readonly property var it: JSON.parse(modelData)[1]
            width: 912; height: it.of ? 72 : 48
            opacity: it.old ? 0.55 : 1
            Words { width: 252; text: member.it.name }
            Words { y: 40; width: 252; dots: 2; text: member.it.of; color: arcade.dusk }
            Repeater {
              model: member.it.parts
              Item {
                id: strength
                required property var modelData
                required property int index
                readonly property int rest: arcade.wall.planLeft(modelData)
                x: 264 + 336 * index; width: 312; height: 48
                Bar { y: 17; width: 144; cells: 8; value: strength.rest / 100; fill: strength.rest <= 10 ? arcade.rose : strength.index ? "#4bb0ff" : "#7dff8a" }
                Words { x: 144; width: 96; horizontalAlignment: Text.AlignRight; text: Commons.I18n.formatNumber(strength.rest) + "%"; color: strength.rest <= 10 ? arcade.rose : arcade.cream }
                Words { x: 246; y: 12; width: 66; dots: 2; horizontalAlignment: Text.AlignRight; text: arcade.wall.planUntil(strength.modelData, true); color: arcade.dusk }
              }
            }
          }
        }
      }
      Grid {
        columns: 3; columnSpacing: 36; rowSpacing: 0
        Repeater {
          model: ScriptModel { values: arcade.wall.rows(arcade.meters) }
          Row {
            id: meter
            required property string modelData
            readonly property var it: JSON.parse(modelData)[1]
            width: 280; height: 48; spacing: 6
            Words { width: 91; text: meter.it.name; color: arcade.lilac }
            Bar { width: 60; cells: 5; value: meter.it.part; fill: meter.it.bad ? arcade.rose : meter.it.color; y: 17 }
            Words { width: 117; horizontalAlignment: Text.AlignRight; text: meter.it.text; color: meter.it.bad ? arcade.rose : arcade.cream }
          }
        }
      }
      Row { // what seldom changes, in small
        id: seldom
        readonly property real words: { var w = 0; for (var i = 0; i < children.length; i++) if (children[i].it) w += children[i].width; return w }
        spacing: Math.max(12, (912 - words) / Math.max(1, arcade.facts.length - 1))
        topPadding: 6
        Repeater {
          model: ScriptModel { values: arcade.wall.rows(arcade.facts) }
          Row {
            required property string modelData
            readonly property var it: JSON.parse(modelData)[1]
            spacing: 9
            Words { dots: 2; text: parent.it[0]; color: arcade.dusk }
            Words { dots: 2; text: parent.it[1]; color: arcade.lilac }
          }
        }
      }
    }
  }

  // Its words, each with the moment it begins; without those, by their length
  function timed(line, next) {
    var till = line.end > line.at ? line.end : Math.min(next ? next.at : line.at + 6000, line.at + 900 + line.text.length * 130)
    var parts = /\s/.test(line.text) || line.text.length < 13 ? line.text.match(/\S+\s*/g) : line.text.match(/[^]{1,2}/g), marks = line.words || [], at = 0, out = []
    for (var i = 0; parts && i < parts.length; i++) {
      var begins = line.at + (till - line.at) * 0.92 * at / line.text.length
      for (var j = 0; j < marks.length && marks[j][1] <= at; j++) begins = marks[j][0]
      out.push({ text: parts[i], at: begins })
      at += parts[i].length
    }
    return out
  }
  readonly property var members: {
    var out = []
    wall.plans.forEach(function(p) { p.pools.forEach(function(q) { out.push({ name: q.name ? q.name.replace(" and ", ", ") : p.name, of: q.name ? p.name : "", old: p.old, parts: q.parts }) }) })
    return out.slice(0, 5)
  }
  readonly property var meters: {
    var m = wall.feed.machine || {}, n = Commons.I18n.formatNumber, out = []
    out.push({ name: tr("cpu"), part: (m.cpu || 0) / 100, text: n(m.cpu || 0) + "%", bad: m.cpu >= 85, color: "#ff8149" })
    ;(m.gpus || []).slice(0, 1).forEach(function(g) { out.push({ name: tr("gpu"), part: g.busy / 100, text: n(g.busy) + "%", bad: g.busy >= 90, color: "#4bb0ff" }) })
    var all = m.memory || 8
    out.push({ name: tr("mem"), part: 1 - (m.free || 0) / all, text: n(m.free || 0, 1) + " GB", bad: m.free < 1, color: "#ff4d9d" })
    ;(m.disks || []).slice(0, 3).forEach(function(d) { out.push({ name: tr(d.kind === "ssd" ? "ssd" : d.kind === "usb" ? "usbShort" : "hddShort"), part: d.used / Math.max(1, d.size), text: d.used >= 999.5 ? n(d.used / 1000, 1) + " TB" : n(d.used) + " GB", bad: d.low, color: "#7dff8a" }) })
    return out
  }
  readonly property var facts: {
    var m = wall.feed.machine || {}, n = Commons.I18n.formatNumber, out = []
    out.push([tr("heat"), m.temp !== undefined && m.temp !== null ? n(m.temp) + "°" : "—"])
    out.push([tr("uptime"), m.uptime || "—"])
    out.push([tr("backup"), wall.day(m.backup)])
    out.push([tr("update"), wall.day(m.update)])
    if (m.speaker) out.push([tr("speaker"), n(m.speaker.pct) + "%"])
    return out
  }

  component Bar: Item { // cells of three dots, lit up to `value`
    id: bar
    property int cells: 10
    property real value: 0
    property color fill: "white"
    height: 18
    readonly property real each: Math.floor(width / cells / 3) * 3
    Row {
      Repeater {
        model: bar.cells
        Item {
          required property int index
          readonly property bool on: bar.value * bar.cells >= index + 0.5 || (index === 0 && bar.value > 0)
          width: bar.each; height: 18
          Rectangle { width: parent.width - 6; height: 18; color: parent.on ? bar.fill : "#251a55" }
          Rectangle { width: parent.width - 6; height: 3; color: parent.on ? Qt.lighter(bar.fill, 1.45) : "#33246e" }
          Rectangle { y: 15; width: parent.width - 6; height: 3; color: parent.on ? Qt.darker(bar.fill, 1.55) : "#1a1240" }
        }
      }
    }
  }
  component Box: Item { // a box from a role-playing game
    Rectangle { x: 6; width: parent.width - 12; height: parent.height; color: arcade.cream }
    Rectangle { y: 6; width: parent.width; height: parent.height - 12; color: arcade.cream }
    Rectangle { x: 6; y: 6; width: parent.width - 12; height: parent.height - 12; color: "#140a3a" }
    Rectangle { x: 12; y: 12; width: parent.width - 24; height: parent.height - 24; color: "transparent"; border { width: 6; color: "#4a35a0" } }
  }
}

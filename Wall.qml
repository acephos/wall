import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// The empty desktop. It covers the bar too, and only draws while the
// workspace is empty, so opening anything covers it and closing brings it back.
// When music is playing (e.g. cast to refryt), it smoothly transitions into a
// hybrid Now Playing + 60 FPS synced lyrics view while keeping clock and active
// agent status visible.
Item {
  id: root

  property var shell: null
  property var feed: ({ agents: { active: [], total: 0, last: "", today: 0 }, weather: {}, machine: {}, note: "", wallpaper: "" })
  // Asked of Hyprland itself with every change: Quickshell's own idea of the
  // workspaces has been wrong after a restart, and the wall stayed away. It is
  // the wall's own monitor that counts, not the one in use: a laptop has two.
  property var covered: ({}) // by monitor, whether something is open on it
  readonly property string monitor: {
    var names = Object.keys(covered)
    return conf.monitor || names.filter(function(name) { return !/^(eDP|LVDS)/.test(name) })[0] || names[0] || ""
  }
  readonly property bool shown: !covered[monitor]
  Process {
    id: askWindows
    running: true
    command: ["sh", "-c", "hyprctl monitors -j; echo ---; hyprctl workspaces -j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var parts = text.split("\n---\n"), open = {}, found = {}
          JSON.parse(parts[1]).forEach(function(space) { open[space.name] = space.windows })
          JSON.parse(parts[0]).forEach(function(at) { found[at.name] = (open[at.activeWorkspace.name] || 0) > 0 || (at.specialWorkspace.name !== "" && open[at.specialWorkspace.name] > 0) })
          if (JSON.stringify(found) !== JSON.stringify(root.covered)) root.covered = found
        } catch (error) {}
      }
    }
    onExited: if (askAgain.due) askAgain.restart()
  }
  Timer {
    id: askAgain
    property bool due: false
    interval: 12
    onTriggered: if (!askWindows.running) { due = false; askWindows.running = true }
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["workspace", "focusedmon", "openwindow", "closewindow", "movewindow", "activespecial", "monitoradded", "monitorremoved", "moveworkspace"].indexOf(event.name) < 0) return
      askAgain.due = true
      askAgain.restart()
    }
  }

  // ~/.config/omarchy/wall.json pairs this wall with the one on the next
  // monitor: {"role": "main"|"side", "name", "peerName", "listen", "peer",
  // "port", "drop"} and more, see README.md. Without it, this is a main wall on its own.
  property var conf: {
    var base = { role: "main", name: "", peerName: "", listen: "", peer: "", port: 7667, drop: 299, fps: 30, fast: 60, look: "calm", sync: 0, monitor: "", picture: "", game: "arcade", gameFile: "" }
    // Caught while it is being written, it reads as nothing: what it said before then still holds
    try { base = Object.assign(base, JSON.parse(confFile.text())) } catch (error) { return kept && kept.conf || base }
    if (kept) kept.conf = base
    return base
  }
  readonly property var kept: ({ conf: null })
  FileView { id: confFile; path: Quickshell.env("WALL_CONF") || Quickshell.env("HOME") + "/.config/omarchy/wall.json"; blockLoading: true; printErrors: false; watchChanges: true; onFileChanged: reload() }
  readonly property bool side: conf.role === "side"
  readonly property real lineY: 1176 // where the line between the walls crosses the main one
  readonly property real gap: 54     // between the two pictures, in the same units

  property var link: ({ linked: false, ms: 0, shown: false, busy: 0, waiting: 0, look: "", ready: "", skew: 0, news: null, music: null })
  // All 8 dual-monitor looks: calm, eyes, ribbons, clockwork, prism, mercury, tectonic, synapse.
  // The main wall decides for both; overrideLook allows sub-millisecond live switching from apportd.
  property string told: ""
  property string overrideLook: ""
  // A new look is taken on both walls at one moment a little ahead (LEAD ms), named by the main
  // wall: what travels between them, and how busy each is, then no longer shows as one before the other.
  readonly property int lookLead: 200
  readonly property string chosenLook: overrideLook !== "" ? overrideLook : conf.look
  property string shownLook: ""
  readonly property string look: side ? (told || conf.look) : (shownLook || chosenLook)
  onChosenLookChanged: {
    if (side || !shownLook) return
    var at = Date.now() + (link.linked ? lookLead : 0)
    send({ set_look: chosenLook, at: at })
    probe("looksend " + chosenLook + " " + at)
    lookTurn.take(chosenLook, at)
  }
  Timer {
    id: lookTurn
    property string next: ""
    function take(name, at) { // at: by the main wall's clock
      next = name
      var wait = at - root.now()
      if (wait > 4 && wait < 1000) { interval = wait; restart() } else { stop(); triggered() }
    }
    onTriggered: { root.probe("turn " + next); if (root.side) root.told = next; else root.shownLook = next }
  }
  // While the owner plays on the other computer, this wall has looks of its own, made for one tall
  // monitor alone. ~/Projects/game says when; the look for the rest of the time is kept underneath.
  readonly property var gameLooks: ["arcade"]
  readonly property string gameLook: gameLooks.indexOf(conf.game) < 0 ? gameLooks[0] : conf.game
  property var game: ({ state: "home" })
  property bool gameShown: false // it is on the screen, also on its way in and out
  property bool gameFull: false  // and covers everything
  FileView {
    id: gameState
    path: root.side ? "" : root.conf.gameFile || Quickshell.env("HOME") + "/.local/state/duo/game.json"
    blockLoading: true; printErrors: false; watchChanges: true
    onFileChanged: reload()
    onTextChanged: { try { root.game = JSON.parse(text()) } catch (error) { root.game = { state: "home" } } }
  }
  function pickLook(name) { // from apportd: a gaming look is kept as such, any other is for the rest of the time
    if (gameLooks.indexOf(name) < 0) { overrideLook = name; return }
    if (name !== gameLook) Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/wall", "game", name])
  }
  readonly property bool strange: look === "eyes"
  readonly property bool pour: look === "ribbons" // made for a tall monitor beside a wide one
  readonly property bool staged: look === "clockwork" || look === "prism" || look === "mercury" || look === "tectonic" || look === "synapse"
  readonly property bool tallLayout: pour || staged
  readonly property bool calm: !strange && !tallLayout
  readonly property bool lively: strange || tallLayout || gameShown // these move with every beat
  // Together with the other machine. Wi-Fi may stumble for a moment; only when
  // it stays silent does this wall go back to standing on its own.
  property bool bonded: false
  onLinkChanged: {
    probeLink()
    if (!side && link.ready) armArt()
    if (link.look && link.look !== told && !lookTurn.running) told = link.look
    if (link.linked && Math.abs(link.skew - skew) > 3) skew = link.skew
    if (link.linked) { apart.stop(); bonded = true }
    else if (bonded && !apart.running) apart.start()
  }
  Timer { id: apart; interval: 6000; onTriggered: root.bonded = false }
  readonly property string linkState: JSON.stringify({
    shown: shown,
    busy: feed.agents.total,
    waiting: feed.agents.active.filter(function(chat) { return chat.waiting }).length,
    look: side ? "" : look,
    ready: side ? sideReady : "",
    news: world.mine,
    jobs: feed.work ? feed.work.jobs : [],
    failed: failedHere,
    music: musicActive ? {
      title: trackTitle, artist: trackArtist, art: displayArtUrl, artAt: artAt, length: trackLengthMs, playing: playerIsPlaying,
      began: startMs, at: playerIsPlaying ? 0 : livePosMs,
      lyrics: hasLyrics ? lyricsStatus : ""
    } : null
  })
  // Who is testing or making sound on either machine, then builds and renders, each the longest running first
  readonly property var openKinds: ["unknown", "playing", "testing"]
  function rank(job) { var at = openKinds.indexOf(job.kind); return at < 0 ? 9 : at }
  readonly property var jobs: (feed.work ? feed.work.jobs : []).concat(link.linked && link.jobs ? link.jobs : []).sort(function(a, b) { return rank(a) - rank(b) || a.began - b.began })
  readonly property var job: jobs.length > 0 ? jobs[0] : null
  // A chat is named before what it does; a sound nobody here knows stands out
  function said(job) {
    if (job.kind === "unknown") return t("soundUnknown").arg(job.name)
    if (job.kind === "playing") return job.by ? t("playingBy").arg(job.by).arg(job.name) : t("playing").arg(job.name)
    if (job.kind === "testing" && job.by) return t("testingBy").arg(job.by).arg(job.name)
    return t(["building", "testing", "rendering"].indexOf(job.kind) < 0 ? "running" : job.kind).arg(job.name)
  }
  // With a song on and no side wall there is no line for it, so it stands where a note would
  readonly property string note: feed.note || (game.state === "waiting" ? t("gameWaiting").arg(conf.peerName || "?") : "") || (musicActive && !bonded && job && rank(job) < 9 ? said(job) : "")
  readonly property string failedHere: feed.work && feed.work.ended && !feed.work.ended.ok ? feed.work.ended.name : ""
  readonly property string failed: failedHere || (link.linked && link.failed ? link.failed : "")
  // The words go on their own, once for each song: the state above changes with every pause and
  // goes at once, and the words would make it long to write, check and read on both machines.
  readonly property string lyricsLink: side ? "" : JSON.stringify({ lyrics: { key: lyricsTrackKey, lines: lyricsStatus === "synced" ? lyricsLines : [] } })
  property var peerLines: [] // the main wall's words, on the side wall
  // Both walls are up, so a song is shown across the two of them. On its own,
  // the main wall shows all of it.
  readonly property bool duet: musicActive && link.linked && link.shown
  readonly property bool solo: tallLayout && !side && musicActive && !duet && hasLyrics // the words move here
  readonly property bool songAcross: side ? link.music !== null && link.shown : duet
  property var songBar: null // the progress bar in view on the main wall
  readonly property bool songLight: side ? link.music !== null : musicActive
  // Written at once: the words first, so the other wall has them when the state says they are there
  property string sentState: ""
  property string sentLyrics: ""
  function writeLink() {
    if (!linkProcess.running) return
    if (lyricsLink && lyricsLink !== sentLyrics) { sentLyrics = lyricsLink; linkProcess.write(lyricsLink + "\n") }
    if (linkState !== sentState) { sentState = linkState; linkProcess.write(linkState + "\n") }
  }
  onLinkStateChanged: writeLink()
  onLyricsLinkChanged: writeLink()
  Process {
    id: linkProcess
    stdinEnabled: true
    property int failures: 0
    property real began: 0
    command: root.helper("link.py", failures).concat(root.conf.listen ? ["listen", root.conf.listen, String(root.conf.port), root.conf.peer] : ["call", root.conf.peer, String(root.conf.port)])
    // Which computer to talk to can change while it runs: then it ends, and starts anew with the new one
    property string runs: ""
    property bool turned: false
    function go() {
      if (running) { if (runs !== String(command)) { turned = true; running = false } }
      else if (root.conf.peer !== "" && !linkRetry.running) { runs = String(command); running = true }
    }
    onCommandChanged: Qt.callLater(go)
    onStarted: { began = Date.now(); root.sentState = ""; root.sentLyrics = ""; root.writeLink() }
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var message = JSON.parse(line)
          if (message.set_look) {
            if (!root.side) root.pickLook(message.set_look) // from apportd: the main wall names the moment
            else if (message.at) { root.probe("lookmsg " + message.set_look + " " + Math.round(message.at - root.now())); lookTurn.take(message.set_look, message.at) }
            else root.told = message.set_look
            return
          }
          if (message.lyrics) {
            root.peerLines = message.lyrics.lines || []
            var was = root.link
            if (was.music) root.link = Object.assign({}, was, { music: Object.assign({}, was.music, { lines: root.peerLines }) })
            return
          }
          if (message.music) message.music.lines = root.peerLines
          if (message.beats) {
            message.beats.forEach(world.hear)
            root.began = message.began
            root.beganAt = Date.now()
            world.delay = message.delay
          }
          else root.link = message
        } catch (error) { console.warn("wall: bad link line") }
      }
    }
    onExited: function(code) {
      if (!turned) failures = root.tally(failures, began, "link", code)
      turned = false
      root.link = { linked: false, ms: 0, shown: false, busy: 0, waiting: 0, look: "", ready: "", skew: 0, news: null, music: null, jobs: [], failed: "" }
      linkRetry.start()
    }
  }
  Timer { id: linkRetry; interval: linkProcess.failures > 3 ? 10000 : 1000; onTriggered: linkProcess.go() }

  function send(message) { if (linkProcess.running) linkProcess.write(JSON.stringify(message) + "\n") }
  readonly property alias world: world
  // One clock for both walls: the main machine's. link.py finds how far off ours is.
  property real skew: 0
  function now() { return side ? Date.now() + skew : Date.now() }
  // Timing probes ("probe": true in wall.json): when each wall did what, by the main wall's clock,
  // and when that first reached the screen, in the journal as "wallprobe".
  readonly property bool probing: conf.probe === true
  property var probed: []
  function probe(what) {
    if (!probing) return
    var at = Math.round(now())
    console.log("wallprobe " + (side ? "side " : "main ") + at + " " + what)
    probed = probed.concat([what])
  }
  Connections {
    target: root
    enabled: root.probing
    function onLookChanged() { root.probe("look " + root.look) }
    function onMusicActiveChanged() { if (!root.side) root.probe("music " + root.musicActive) }
    function onPlayerIsPlayingChanged() { if (!root.side) root.probe("playing " + root.playerIsPlaying) }
    function onTrackKeyChanged() { if (!root.side) root.probe("track " + root.trackTitle) }
    function onLyricsStatusChanged() { if (!root.side) root.probe("lyrics " + root.lyricsStatus) }
    function onDisplayArtUrlChanged() { root.probe("pick " + Math.round(root.artAt - Date.now())) }
  }
  property int sidePosMs: 0
  Timer {
    interval: 1000; repeat: true
    running: root.probing && (root.side ? !!(root.link.music && root.link.music.playing) : root.playerIsPlaying)
    onTriggered: root.probe("pos " + (root.side ? root.sidePosMs : root.livePosMs))
  }
  property var lastMusic: null
  function probeLink() {
    if (!side || !probing) return
    var m = link.linked ? link.music : null, was = lastMusic
    if (!!m !== !!was) probe("music " + !!m)
    if (m && was && m.title !== was.title) probe("track " + m.title)
    if (m && (!was || m.playing !== was.playing)) probe("playing " + m.playing)
    if (m && (!was || m.lyrics !== was.lyrics)) probe("lyrics " + (m.lyrics || "none"))
    lastMusic = m
  }
  property real sungHeight: 100
  property bool singing: false // a line of the lyrics is being sung now
  property real sidePosition: 0 // the song's, as the side wall follows it
  World {
    id: world
    wall: root
    running: root.shown
    position: root.side ? root.sidePosition : root.trackLengthMs > 0 ? root.livePosMs / root.trackLengthMs : 0
  }

  function t(key) { return strings.t(key) }
  function tn(key, count) { return strings.tn(key, count).arg(Commons.I18n.formatNumber(count)) }
  function elapsed(minutes) { return minutes < 1 ? strings.t("justStarted") : tn("elapsed", minutes) }

  // What is left of the owner's plans, as T3 Code asked last. One whose time has come has filled up again
  readonly property var plans: feed.plans || []
  function planLeft(part) { return part.until && new Date(part.until) <= clock.date ? 100 : part.left }
  function planPart(part) { return part.name ? part.name.replace(" and ", ", ") : t(part.kind === "session" || part.kind === "weekly" || part.kind === "monthly" ? part.kind : "allowance") }
  function planUntil(part, short) { // short: only the largest of its units
    var m = part.until ? Math.ceil((new Date(part.until) - clock.date) / 60000) : 0, h = Math.floor(m / 60), d = Math.floor(h / 24)
    return !(m > 0) ? "" : d > 0 ? d + "d" + (short ? "" : " " + h % 24 + "h") : h > 0 ? h + "h" + (short ? "" : " " + m % 60 + "m") : m + "m"
  }
  // Omarchy has the marks of all these tools; without one a small robot stands there
  function planMark(id) {
    var own = { claudeAgent: "claude", antigravity: "agy" }
    return Util.fileUrl("/usr/share/omarchy/shell/plugins/agents/assets/" + (own[id] || String(id).replace(/[^a-z0-9-]/gi, "")) + ".svg")
  }

  // Colors picked from the painting, not from the theme
  // Rows for a ScriptModel, which makes again only those that differ: most
  // news changes one reading, not every text on the wall.
  function rows(list) { return list.map(function(row, index) { return JSON.stringify([index, row]) }) }
  readonly property var musicChats: feed.agents.active.slice(0, note ? 1 : 2)

  readonly property color ink: look === "prism" ? "#e6eef8" : look === "mercury" ? "#dff2f6" : look === "tectonic" ? "#efe2d8" : look === "synapse" ? "#ebe4f8" : look === "clockwork" ? "#efe6d6" : pour ? "#e9e0d2" : strange ? "#e2dbd0" : "#d3cbb8"
  readonly property color brightInk: look === "prism" ? "#ffffff" : look === "mercury" ? "#f2fdff" : look === "tectonic" ? "#fff6ee" : look === "synapse" ? "#faf6ff" : look === "clockwork" ? "#fff8e8" : pour ? "#fff8ec" : strange ? "#f7f1e6" : "#f5efe2"
  readonly property color paper: look === "prism" ? "#040508" : look === "mercury" ? "#080b10" : look === "tectonic" ? "#070607" : look === "synapse" ? "#05040a" : look === "clockwork" ? "#070706" : pour ? "#0a0808" : strange ? "#060409" : "#12100e"
  readonly property color accent: look === "prism" ? "#7ce8ff" : look === "mercury" ? "#6cc8ee" : look === "tectonic" ? "#ff6e38" : look === "synapse" ? "#a57aff" : look === "clockwork" ? "#e6b355" : pour ? "#efa443" : strange ? "#cfc4b4" : "#c9a45c"
  // The word being sung: soft starlight-ivory on mercury so lyrics blend into the aurora sky
  readonly property color hot: look === "prism" ? "#ffffff" : look === "mercury" ? "#f4efe4" : look === "tectonic" ? "#ffc96b" : look === "synapse" ? "#5ef2ff" : look === "clockwork" ? "#ffd875" : pour ? "#ffc65c" : strange ? Qt.hsva(world.turn, 0.62, 1, 1) : "#ffd98a"
  readonly property color alert: tallLayout ? "#ff6a4d" : strange ? "#ff5f4a" : Commons.Color.urgent

  readonly property string face: "Adwaita Sans"
  readonly property string serif: serifFile.font.family // the strange clock's
  FontLoader { id: serifFile; source: Qt.resolvedUrl("fonts/InstrumentSerif.ttf") }

  // Live MPRIS player selection: prefer refryt (even across brief track-switch
  // buffering pauses), else any playing MPRIS player with track metadata.
  readonly property var mprisPlayers: Mpris.players ? Mpris.players.values : []
  readonly property var refrytPlayer: {
    for (var i = 0; i < mprisPlayers.length; i++) {
      var p = mprisPlayers[i]
      if (!p) continue
      if (String(p.dbusName || "").toLowerCase().indexOf("refryt") !== -1) return p
    }
    return null
  }
  readonly property var playingPlayer: {
    if (refrytPlayer && refrytPlayer.isPlaying && (refrytPlayer.trackTitle || refrytPlayer.trackArtist)) {
      return refrytPlayer
    }
    for (var i = 0; i < mprisPlayers.length; i++) {
      var p = mprisPlayers[i]
      if (!p || !p.isPlaying) continue
      if (p.trackTitle || p.trackArtist) return p
    }
    return null
  }

  // A skip also looks like a pause, but the player names the next song with it.
  // So a pause ends the music view at once, unless the song changed (it is
  // loading) or had just ended (the next one is about to come).
  property bool pauseHold: false
  property bool loading: false
  property string playedTitle: ""
  Timer {
    id: pauseHoldTimer
    interval: 180
    onTriggered: {
      var ended = root.trackLengthMs > 0 && root.livePosMs > root.trackLengthMs - 2500
      if (!root.loading && (ended || root.trackTitle !== root.playedTitle)) {
        root.loading = true
        interval = ended ? 2500 : 8000
        restart()
      } else root.pauseHold = false
    }
  }

  readonly property var musicPlayer: {
    if (side) return null // the side wall shows what the main one plays
    if (playingPlayer) return playingPlayer
    if (pauseHold && refrytPlayer && (refrytPlayer.trackTitle || refrytPlayer.trackArtist)) return refrytPlayer
    return null
  }
  readonly property bool playerIsPlaying: playingPlayer !== null
  readonly property bool musicActive: musicPlayer !== null
  readonly property string trackTitle: musicPlayer ? String(musicPlayer.trackTitle || "") : ""
  readonly property string trackArtist: musicPlayer ? String(musicPlayer.trackArtist || "") : ""
  readonly property string trackAlbum: musicPlayer ? String(musicPlayer.trackAlbum || "") : ""
  readonly property string trackVideo: {
    var found = /[?&]v=([\w-]{11})(&|$)/.exec(musicPlayer && musicPlayer.metadata ? String(musicPlayer.metadata["xesam:url"] || "") : "")
    return found ? found[1] : ""
  }
  readonly property string mprisArtUrl: musicPlayer ? String(musicPlayer.trackArtUrl || "") : ""
  readonly property int trackLengthMs: musicPlayer && musicPlayer.length > 0 ? Math.round(musicPlayer.length * 1000) : 0
  readonly property string trackKey: musicActive ? (trackTitle + "\u001f" + trackArtist + "\u001f" + Math.round(trackLengthMs / 5000)) : ""

  // Lyrics state fetched once per track by lyrics.py
  property string lyricsTrackKey: ""
  property string lyricsStatus: "none"   // "loading" | "synced" | "plain" | "none"
  property var lyricsLines: []
  property string lyricsCover: ""
  // Only render lyrics when genuinely time-synced; untimed ("plain") lyrics
  // fall back gracefully to the full-bleed visuals / hero album showcase.
  // Only the playing song's: the next one's name comes in parts, and the last words must not show under it
  readonly property bool hasLyrics: lyricsStatus === "synced" && lyricsLines.length > 0 && lyricsTrackKey === trackKey
  // The cover shown. At a new song it waits a moment for lyrics.py's cover, so the picture changes once and
  // not twice; then both walls change to it at artAt, by this clock, once each has it loaded.
  // The player's own cover is the album's, square, and comes with the song, so it is taken at once;
  // only for a video's frame (or none) does it wait up to 0.9 s for lyrics.py's. Then the walls
  // load it behind what they show, and when both have it the main wall names the moment (artAt,
  // 0 until then) a few ms ahead, and both change to it together. A pause keeps it, so it is
  // back at once; after 15 s of silence it is let go.
  property string displayArtUrl: ""
  property double artAt: 0
  property double pickedAt: 0
  property string coverReady: "" // what this wall has loaded, for the cover and for its light
  property string lightReady: ""
  property string sideReady: ""  // on the side wall: what its light has loaded, told to the main wall
  function squareArt(url) { return url.indexOf("https://") === 0 && url.indexOf("i.ytimg.com") < 0 && url.indexOf("ytimg.com/vi") < 0 }
  function pickArt() {
    if (side) return
    if (!musicActive) { if (displayArtUrl) forgetArt.restart(); return }
    forgetArt.stop()
    var best = squareArt(mprisArtUrl) ? mprisArtUrl : (lyricsCover || mprisArtUrl)
    if (best && best !== displayArtUrl) { artAt = 0; pickedAt = Date.now(); displayArtUrl = best; armArt() }
  }
  function armArt() {
    if (side || artAt > 0 || !displayArtUrl) return
    var url = displayArtUrl, mine = lightReady === url && coverReady === url, theirs = !duet || link.ready === url
    // The other wall is waited for up to 1.5 s, this one (which has to show it) up to 6 s;
    // one that does not load is not waited for.
    var waited = Date.now() - pickedAt, limit = mine ? 1500 : 6000
    if ((mine && theirs) || waited >= limit) {
      armLate.stop()
      artAt = Date.now() + (duet ? Math.min(200, Math.max(100, link.ms * 2 + 60)) : 0) // the other wall hears of it in time
    } else {
      armLate.interval = Math.max(20, limit - waited)
      armLate.restart()
    }
  }
  Timer { id: armLate; interval: 1500; onTriggered: root.armArt() }
  Timer { id: forgetArt; interval: 15000; onTriggered: if (!root.musicActive) { root.displayArtUrl = ""; root.artAt = 0 } }
  onCoverReadyChanged: armArt()
  onLightReadyChanged: armArt()
  Timer { id: artWait; interval: 900; onTriggered: root.pickArt() }
  onLyricsCoverChanged: if (lyricsCover && artWait.running) { artWait.stop(); pickArt() } else if (lyricsCover && !squareArt(mprisArtUrl)) pickArt()
  onMprisArtUrlChanged: {
    if (squareArt(mprisArtUrl)) { artWait.stop(); pickArt() }
    else if (!artWait.running && !lyricsCover) artWait.restart()
  }
  onLyricsStatusChanged: if (lyricsStatus !== "loading" && artWait.running) { artWait.stop(); pickArt() }

  // Smooth local playback position clock anchored to MPRIS
  property double anchorPosMs: 0
  property double anchorWallMs: 0
  property int livePosMs: 0
  readonly property int songSecond: Math.floor(livePosMs / 1000) // the texts change only with this

  // When the song would have begun, by the main machine's clock. ear.c finds it
  // to some ms; what the player itself says can be a second old.
  property double began: 0
  property double beganAt: 0 // when that was last heard
  property double startMs: 0 // the same for the other wall, told again only for a jump
  readonly property string playerBus: musicPlayer ? String(musicPlayer.dbusName || "") : ""
  function settle(when) {
    beganAt = Date.now()
    anchorPosMs = 0
    anchorWallMs = when + conf.sync
  }
  onAnchorWallMsChanged: start()
  onAnchorPosMsChanged: start()
  function start() {
    if (side) return
    began = Math.round(anchorWallMs - anchorPosMs)
    if (Math.abs(began - startMs) > 120) startMs = began
  }

  function syncPosition(force) {
    if (!musicPlayer || (!force && Date.now() - beganAt < 4000)) return
    var reported = Math.max(0, Math.round((musicPlayer.position || 0) * 1000))
    var now = Date.now()
    if (force || Math.abs(reported - livePosMs) > 1200) {
      anchorPosMs = reported
      anchorWallMs = now
      livePosMs = reported
    }
  }

  function formatDuration(ms) {
    var total = Math.max(0, Math.floor((ms || 0) / 1000))
    var mins = Math.floor(total / 60)
    var secs = total % 60
    return mins + ":" + (secs < 10 ? "0" + secs : String(secs))
  }

  readonly property int activeLineIndex: {
    if (!hasLyrics) return -1
    var target = livePosMs + 200
    var lines = lyricsLines // read once, this runs for every frame
    var idx = -1
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].at <= target) idx = i
      else break
    }
    return idx
  }

  function updateLyricsForTrack() {
    if (!musicActive || !trackKey) { // kept: the same song again shows them at once
      return
    }
    syncPosition(true)
    if (trackKey !== lyricsTrackKey) {
      lyricsTrackKey = trackKey
      lyricsStatus = "loading"
      lyricsLines = []
      lyricsCover = ""
      lyricsProcess.running = false
      lyricsProcess.command = [
        "python3", "-I",
        decodeURIComponent(String(Qt.resolvedUrl("lyrics.py")).replace("file://", "")),
        trackTitle,
        trackArtist,
        trackAlbum,
        String(Math.round(trackLengthMs / 1000)),
        trackVideo
      ]
      lyricsProcess.running = true
    }
  }

  Component.onCompleted: {
    shownLook = chosenLook
    if (playerIsPlaying) pauseHold = true
    updateLyricsForTrack()
  }
  onTrackKeyChanged: {
    if (playerIsPlaying) playedTitle = trackTitle
    if (!musicActive) return
    if (squareArt(mprisArtUrl) || !displayArtUrl) pickArt(); else artWait.restart()
    lyricsKick.restart() // a skip names the title, artist and length one by one: ask once, for all of them
  }
  Timer { id: lyricsKick; interval: 40; onTriggered: root.updateLyricsForTrack() }

  onPlayerIsPlayingChanged: {
    if (playerIsPlaying) {
      pauseHoldTimer.stop()
      pauseHold = true
      playedTitle = trackTitle
      syncPosition(true)
    } else if (pauseHold) {
      loading = false
      pauseHoldTimer.interval = 180
      pauseHoldTimer.restart()
    }
  }

  onMusicActiveChanged: {
    pickArt()
    if (musicActive) updateLyricsForTrack()
  }

  Connections {
    target: root.musicPlayer
    function onPositionChanged() { root.syncPosition(false) }
    function onPlaybackStateChanged() { root.syncPosition(true) }
  }

  // Called with every step of the shared world, so nothing else asks for frames
  function advance() {
    if (!playerIsPlaying) return
    var next = Math.max(0, Math.round(anchorPosMs + Date.now() - anchorWallMs))
    livePosMs = trackLengthMs > 0 ? Math.min(next, trackLengthMs) : next
  }

  // Periodic D-Bus position re-sync so phone seeks snap smoothly
  Timer {
    id: posSyncTimer
    interval: 1500
    repeat: true
    running: root.shown && root.playerIsPlaying
    onTriggered: {
      if (root.musicPlayer && root.musicPlayer.positionSupported) {
        root.musicPlayer.positionChanged()
      }
      root.syncPosition(false)
    }
  }

  Process {
    id: lyricsProcess
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var obj = JSON.parse(line)
          if (!obj || typeof obj !== "object") return
          var st = String(obj.status || "none")
          var arr = Array.isArray(obj.lines) ? obj.lines : []
          var cov = typeof obj.cover === "string" && obj.cover.indexOf("https://") === 0 ? obj.cover : ""
          root.lyricsCover = cov
          if ((st === "synced" || st === "plain") && arr.length > 0) {
            root.lyricsLines = arr
            root.lyricsStatus = st
          } else {
            root.lyricsLines = []
            root.lyricsStatus = "none"
          }
        } catch (error) {
          root.lyricsLines = []
          root.lyricsStatus = "none"
        }
      }
    }
    onExited: function(code) {
      if (code !== 0 && !running && root.lyricsStatus === "loading") { // not the one stopped for the next song
        root.lyricsLines = []
        root.lyricsStatus = "none"
      }
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  SystemClock { id: clock; precision: SystemClock.Minutes }

  // The program in feed/, or its Python twin where that is not built or has given up three times
  readonly property string folder: decodeURIComponent(String(Qt.resolvedUrl(".")).replace("file://", "")).replace(/\/$/, "")
  function helper(twin, failures) {
    return ["sh", "-c", 'n=$1; twin=$2; shift 2; [ "$n" -lt 3 ] && [ -x "$0/feed/feed" ] && exec "$0/feed/feed" "$@"; exec python3 -I "$0/$twin" "$@"',
      folder, String(failures), twin]
  }
  // Failures in a row; one after ten good minutes is the first of a new row
  function tally(failures, began, name, code) {
    var now = failures < 3 && Date.now() - began > 600000 ? 1 : failures + 1
    console.warn("wall: the " + name + " helper ended with " + code + ", failure " + now)
    return now
  }
  Process {
    id: feedProcess
    property int failures: 0
    property real began: 0
    running: root.shown
    command: root.helper("feed.py", failures)
    stdout: SplitParser {
      onRead: function(line) {
        try { root.feed = JSON.parse(line) } catch (error) { console.warn("wall: bad feed line") }
      }
    }
    onStarted: began = Date.now()
    onExited: function(code) {
      if (!root.shown) return
      failures = root.tally(failures, began, "feed", code)
      retry.start()
    }
  }
  Timer { id: retry; interval: feedProcess.failures > 3 ? 10000 : 1000; onTriggered: if (root.shown) feedProcess.running = true }

  function day(ms) {
    if (!ms) return strings.t("unknown")
    return new Date(ms).toLocaleString(Qt.locale(Commons.I18n.formatLocale), "ddd HH:mm")
  }

  component Digits: Text {
    textFormat: Text.PlainText
    renderType: Text.CurveRendering // sharp at every size, it shrinks for a song
    font.family: root.face
    font.pixelSize: 390
    font.letterSpacing: -18
    font.features: ({ "tnum": 1 })
    verticalAlignment: Text.AlignVCenter
    Layout.preferredHeight: 310
    Layout.leftMargin: -21
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: root.face
    font.pixelSize: 30
    wrapMode: Text.Wrap
  }

  // Text that stands still, drawn once into a picture. Every frame then shows
  // it with one quad instead of one for each style of text. `of` must not move
  // while `still`, and lies at whole pixels.
  component Still: ShaderEffectSource {
    property Item of: null
    property bool still: true
    sourceItem: still ? of : null
    sourceRect: Qt.rect(-24, -24, width, height) // with what reaches outside its box
    hideSource: still
    visible: still && of.visible
    width: of.width + 48; height: Math.ceil(of.height) + 48
  }

  // A Rectangle that grows would have the renderer sort everything again
  component SongFill: ShaderEffect {
    anchors.fill: parent
    property vector2d size: Qt.vector2d(width, height)
    property real radius: 3
    property real filled: visible && root.trackLengthMs > 0 ? width * Math.min(1, root.livePosMs / root.trackLengthMs) : 0
    property color color: root.accent
    fragmentShader: Qt.resolvedUrl("shaders/bar.frag.qsb")
  }

  component RoundedArt: Item {
    id: artBox
    property string artUrl: ""
    property real cornerRadius: 24
    property color fallbackFill: Util.alpha(root.ink, 0.08)
    // The next cover loads behind this one and takes its place at root.artAt, as the light does
    property int front: 0
    property string shownUrl: ""
    readonly property var artImg: front === 0 ? artA : artB
    onArtUrlChanged: load()
    Component.onCompleted: load()
    function load() {
      if (artUrl === "") { shownUrl = ""; artA.source = ""; artB.source = ""; return }
      if (artUrl === shownUrl) return
      var back = front === 0 ? artB : artA
      if (String(back.source) !== artUrl) back.source = artUrl
      else if (back.status === Image.Ready) ready()
    }
    function ready() {
      root.coverReady = artUrl
      if (root.artAt <= 0) return // the moment is named once both walls have it
      var wait = root.artAt - Date.now()
      if (wait > 4 && wait < 3000) { artSwap.interval = wait; artSwap.restart() } else artSwap.go()
    }
    Connections {
      target: root
      function onArtAtChanged() {
        var back = artBox.front === 0 ? artB : artA
        if (root.artAt > 0 && artBox.artUrl !== artBox.shownUrl && back.status === Image.Ready && String(back.source) === artBox.artUrl) artBox.ready()
      }
    }
    Timer {
      id: artSwap
      onTriggered: go()
      function go() {
        var back = artBox.front === 0 ? artB : artA
        if (back.status !== Image.Ready || String(back.source) !== artBox.artUrl) return
        artBox.front = 1 - artBox.front
        artBox.shownUrl = artBox.artUrl
        root.probe("cover")
      }
    }

    Rectangle {
      anchors.fill: parent
      visible: artImg.status !== Image.Ready
      radius: artBox.cornerRadius
      color: artBox.fallbackFill
      border.width: 1
      border.color: Util.alpha(root.ink, 0.16)
    }

    Image {
      id: artA
      sourceSize: Qt.size(544, 544) // as the player gives it, and the same everywhere: one download for all
      asynchronous: true
      smooth: true
      visible: false
      onStatusChanged: if (status === Image.Ready && artBox.front !== 0 && String(source) === artBox.artUrl) artBox.ready()
    }
    Image {
      id: artB
      sourceSize: Qt.size(544, 544) // as the player gives it, and the same everywhere: one download for all
      asynchronous: true
      smooth: true
      visible: false
      onStatusChanged: if (status === Image.Ready && artBox.front !== 1 && String(source) === artBox.artUrl) artBox.ready()
    }

    ShaderEffect {
      anchors.fill: parent
      anchors.margins: -72 // room for the cover's light
      visible: artImg.status === Image.Ready
      property var src: artImg
      property real radius: artBox.cornerRadius
      property vector2d size: Qt.vector2d(artBox.width, artBox.height)
      property vector2d full: Qt.vector2d(width, height)
      property vector2d uvScale: fill
      // No beat: the light around the cover swells and settles with the low notes, softly
      property real swell: root.lively && root.musicActive ? Math.min(1, root.world.soft0.x * 0.8 + root.world.soft0.y * 0.3) : 0
      Behavior on swell { NumberAnimation { duration: Style.duration(380); easing.type: Easing.OutCubic } }
      property real glow: root.musicActive ? 0.30 + 0.55 * swell : 0
      Behavior on glow { enabled: !root.musicActive; NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
      readonly property vector2d fill: {
        var iw = artImg.implicitWidth, ih = artImg.implicitHeight, bw = artBox.width, bh = artBox.height
        if (iw <= 0 || ih <= 0 || bw <= 0 || bh <= 0) return Qt.vector2d(1, 1)
        var ia = iw / ih, ba = bw / bh
        return ia > ba ? Qt.vector2d(ba / ia, 1) : Qt.vector2d(1, ia / ba)
      }
      fragmentShader: Qt.resolvedUrl("shaders/art.frag.qsb")
    }

    Text {
      anchors.centerIn: parent
      visible: artImg.status !== Image.Ready
      textFormat: Text.PlainText
      text: "󰝚"
      font.family: Style.font.family
      font.pixelSize: Math.round(Math.min(artBox.width, artBox.height) * 0.36)
      color: Util.alpha(root.ink, 0.35)
    }
  }

  component MetricGrid: Item {
    id: mgrid
    property var machine: ({})
    implicitHeight: metrics.height + 20 + quiet.height

    readonly property real cell: Math.floor((width - metrics.columnSpacing * 4) / 5)
    readonly property bool wide: (machine && machine.gpus || []).length > 1 // two graphics chips take the place of the uptime
    readonly property var uptime: ({ icon: "\u{F0150}", label: strings.t("uptime"), value: machine && machine.uptime || "—", alert: false })
    readonly property var facts: {
      var m = machine || {}, spk = m.speaker
      return (wide ? [uptime] : []).concat([
        { icon: "\u{F006F}", label: strings.t("backup"), value: root.day(m.backup), alert: false },
        { icon: "\u{F06B0}", label: strings.t("update"), value: root.day(m.update), alert: false }
      ], spk ? [{ icon: "\u{F09A2}", label: String(spk.name || ""), value: Commons.I18n.formatNumber(spk.pct) + "%", alert: spk.pct <= 15 }] : [])
    }
    readonly property var items: {
      var m = machine || {}
      return [
        {
          icon: "\u{F0EE0}",
          label: strings.t("cpu"),
          value: m.cpu !== undefined && m.cpu !== null ? Commons.I18n.formatNumber(m.cpu) + "%" : "—",
          heat: m.temp,
          alert: m.cpu >= 85
        }
      ].concat((m.gpus || []).map(function(g) {
        return { icon: "\u{F08AE}", label: strings.t(g.kind), value: Commons.I18n.formatNumber(g.busy) + "%", heat: g.temp, alert: g.busy >= 90 }
      }), [
        {
          icon: "\u{F0210}",
          label: strings.t("fan"),
          value: m.fans && m.fans.length ? Commons.I18n.formatNumber(m.fans[0]) + " rpm" : "—",
          alert: false
        },
        {
          icon: "\u{F035B}",
          label: strings.t("memory"),
          value: m.free ? Commons.I18n.formatNumber(m.free, 1) + " GB" : "—",
          alert: m.free !== undefined && m.free !== null && m.free < 1.0
        }
      ], wide ? [] : [uptime])
    }

    Grid {
    id: metrics
    columns: 5; columnSpacing: 20; rowSpacing: 24
    Repeater {
      model: ScriptModel { values: root.rows(mgrid.items) }
      Column {
        required property string modelData
        readonly property var reading: JSON.parse(modelData)[1]
        width: mgrid.cell
        spacing: 8

        Row {
          spacing: 10
          Text {
            textFormat: Text.PlainText
            text: reading.icon
            font.family: Style.font.family
            font.pixelSize: 24
            color: reading.alert ? root.alert : root.accent
            anchors.verticalCenter: parent.verticalCenter
          }
          Label {
            text: reading.label
            color: root.ink
            opacity: 0.78
            font.pixelSize: 21
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
          }
        }

        Row {
          spacing: 10
          Label {
            width: Math.min(implicitWidth, mgrid.cell)
            text: reading.value
            color: reading.alert ? root.alert : root.brightInk
            opacity: 0.96
            font.pixelSize: 29
            font.weight: Font.DemiBold
            font.features: ({ "tnum": 1 })
            maximumLineCount: 1
            elide: Text.ElideRight
          }
          Label {
            visible: typeof reading.heat === "number"
            text: visible ? Commons.I18n.formatNumber(reading.heat) + "°C" : ""
            color: reading.heat >= 95 ? root.alert : root.ink
            opacity: reading.heat >= 95 ? 1 : 0.7
            font.pixelSize: 29
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
          }
        }
      }
    }
    }
    Row { // what changes once a day: one quiet line
      id: quiet
      anchors { top: metrics.bottom; topMargin: 20 }
      height: 28; spacing: 28
      Repeater {
        model: ScriptModel { values: root.rows(mgrid.facts) }
        Row {
          required property string modelData
          readonly property var fact: JSON.parse(modelData)[1]
          width: Math.floor((mgrid.width - quiet.spacing * (mgrid.facts.length - 1)) / mgrid.facts.length)
          spacing: 10
          Text {
            textFormat: Text.PlainText
            text: fact.icon; font.family: Style.font.family; font.pixelSize: 24
            color: fact.alert ? root.alert : root.accent
            anchors.verticalCenter: parent.verticalCenter
          }
          Label { text: fact.label; opacity: 0.78; font.pixelSize: 21; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
          Label { text: fact.value; color: fact.alert ? root.alert : root.brightInk; font.pixelSize: 21; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }); anchors.verticalCenter: parent.verticalCenter }
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData
      readonly property real unit: width / 1080

      screen: modelData
      visible: !root.covered[modelData.name]
      color: root.paper
      surfaceFormat.opaque: true
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "acephos-wall"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      Item {
        id: probeHook
        Connections {
          target: root.probing && panel.modelData.name === root.monitor ? probeHook.Window.window : null
          enabled: root.probed.length > 0
          function onFrameSwapped() {
            var at = Math.round(root.now()), done = root.probed
            root.probed = []
            for (var i = 0; i < done.length; i++) console.log("wallprobe " + (root.side ? "side " : "main ") + at + " shown " + done[i])
          }
        }
      }

      Item { // the wall as it always is; a gaming look covers it
      id: usual
      anchors.fill: parent
      visible: !root.gameFull
      // The painting, its paint still running
      Image {
        id: painting
        anchors.fill: parent
        source: !root.side && root.feed.wallpaper ? Util.fileUrl(root.feed.wallpaper) : ""
        sourceSize: Qt.size(panel.width, panel.height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        layer.enabled: !root.side
      }
      Image {
        id: adam
        anchors.fill: parent
        source: root.side ? "" : Qt.resolvedUrl("adam.webp")
        asynchronous: true
        visible: false
        layer.enabled: !root.side
      }
      // The cover's light while music plays (blurred once, sampled by Effect)
      Atmosphere {
        id: air
        visible: !root.side
        active: !root.side && panel.visible
        art: root.displayArtUrl
        switchAt: root.artAt
        on: root.musicActive
        onSwapped: root.probe("light")
        onLoaded: function(url) { root.lightReady = url }
      }

      Loader {
        active: !root.side
        sourceComponent: Item {
          Eyes {
            visible: root.strange
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world
            cover: air.source
            shade: !root.musicActive ? Qt.vector4d(0.0, 0.12, 1, 1) : root.duet ? Qt.vector4d(0.10, 0.22, 1, 1) : Qt.vector4d(0.42, 0.60, 1, 1)
            stops: Qt.vector4d(0.46, 0.67, root.world.dim, air.fade)
          }
          Backdrop {
            visible: root.pour && air.fade > 0
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world; cover: air.source; fade: air.fade
          }
          Ribbons {
            visible: root.pour
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world
            cover: air.source; tint: air.fade
          }
          Stage {
            visible: root.staged || warming !== ""
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world
            look: root.look
            cover: air.source; tint: air.fade
            level: false
            sung: false
          }
          Effect {
            id: calm
            visible: root.calm
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world
            picture: painting
            together: adam
            cover: air.source
            halo: Qt.vector4d(738, 300, 235, painting.status === Image.Ready ? 1 : 0)
            drips: Qt.vector4d(734, 112, 330, 1450)
            shade: !root.musicActive ? Qt.vector4d(0.10, 0.15, 0.80, 0.94) : root.duet ? Qt.vector4d(0.30, 0.36, 0.80, 0.90) : Qt.vector4d(0.62, 0.72, 0.88, 0.96)
            stops: root.musicActive ? Qt.vector4d(root.duet ? 0.28 : 0.38, root.duet ? 0.54 : 0.68, root.world.dim, air.fade) : Qt.vector4d(0.30, 0.60, root.world.dim, air.fade)
          }

          Dust {
            visible: root.calm
            width: 1080; height: panel.height / panel.unit
            scale: panel.unit; transformOrigin: Item.TopLeft
            world: root.world
          }
        }
      }

      Loader {
        active: root.side
        width: 2160
        height: panel.height / scale
        scale: panel.width / 2160
        transformOrigin: Item.TopLeft
        sourceComponent: Side { wall: root; active: panel.visible }
      }

      // The song under its cover, left out of the dimming so it stands clear of
      // the cover's light.
      Column {
        x: 84 * panel.unit; y: 978 * panel.unit; z: 1
        width: 912
        scale: panel.unit; transformOrigin: Item.TopLeft
        spacing: 8
        opacity: !root.side && root.duet && !root.tallLayout ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
        Label {
          width: parent.width; height: 66
          horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
          text: root.trackTitle
          color: "#fffaf0"
          font.pixelSize: 54; font.weight: Font.Bold; font.letterSpacing: -0.5
          fontSizeMode: Text.HorizontalFit; minimumPixelSize: 38
          wrapMode: Text.NoWrap; maximumLineCount: 1; elide: Text.ElideRight
        }
        Label {
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: root.trackArtist
          color: "#e6c583"
          font.pixelSize: 34; font.weight: Font.DemiBold
          wrapMode: Text.NoWrap; maximumLineCount: 1; elide: Text.ElideRight
        }
      }

      Item {
        visible: !root.side
        opacity: 1 - root.world.dim
        width: 1080
        height: panel.height / panel.unit
        scale: panel.unit
        transformOrigin: Item.TopLeft

        // For a song across both walls the clock glides to the top.
        QtObject {
          id: clockLift
          property real value: root.duet ? 1 : 0
          Behavior on value { NumberAnimation { duration: Style.duration(420); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
        }

        // ============================================================
        // 1. IDLE WALL (unchanged calm clock + weather + agent threads)
        // ============================================================
        ColumnLayout {
          id: idle
          // Not over a cover's light: the fine edges of text come out a shade off there.
          readonly property bool resting: panel.unit === 1 && !root.musicActive && opacity === 1 && clockLift.value === 0
          anchors { fill: parent; leftMargin: 84; rightMargin: 84; topMargin: 84; bottomMargin: 76 }
          spacing: 0
          opacity: root.musicActive && !root.duet && !root.tallLayout ? 0 : 1
          visible: opacity > 0.01
          Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }

          // Clock / top clearance — staged walls keep chats strictly below LinkLine (y = 1176)
          Item { id: above; readonly property real drop: root.staged ? 1096 : root.pour ? 860 : (root.lineY - 500) * (1 - clockLift.value); Layout.preferredHeight: drop; Layout.minimumHeight: drop; Layout.maximumHeight: drop }
          Item {
            id: dial
            visible: !root.tallLayout
            readonly property real size: 1 - 0.24 * clockLift.value // a little smaller over a cover
            Layout.fillWidth: true
            implicitHeight: dialRows.implicitHeight * size
            ColumnLayout {
              id: dialRows
              width: parent.width
              spacing: 0
              scale: dial.size; transformOrigin: Item.Top
              RowLayout {
                spacing: 18 // ends at the right margin
                visible: !root.strange
                Digits { text: Qt.formatTime(clock.date, "HH"); color: root.ink; font.weight: Font.Bold }
                Digits { text: Qt.formatTime(clock.date, "mm"); color: root.ink; font.weight: Font.Thin }
              }
              Eerie {
                visible: root.strange
                Layout.fillWidth: true; Layout.preferredHeight: 310
                wall: root
                text: Qt.formatTime(clock.date, "HH:mm")
                middle: clockLift.value
                off: Qt.vector2d(84, 676 - 592 * clockLift.value)
                home: Qt.vector2d(540, 640)
              }
              RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 20
                JobText { // without the side wall the words stand here, in place of the date
                  id: work
                  visible: shown && !root.bonded
                  wall: root; active: visible
                  room: 740
                }
                Item { visible: work.visible; Layout.fillWidth: true }
                Label {
                  visible: !work.visible
                  Layout.fillWidth: true
                  text: clock.date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM")
                  font.pixelSize: 44; font.weight: Font.Medium
                }
                Label {
                  visible: !!root.feed.weather.temp
                  text: root.feed.weather.icon || ""
                  font.family: Style.font.family; font.pixelSize: 44; color: root.accent
                }
                Label { visible: !!root.feed.weather.temp; text: root.feed.weather.temp || ""; font.pixelSize: 44; font.weight: Font.Medium }
              }
            }
          }
          // Where the clock was; the cover stands here
          Item { id: beneath; readonly property real room: root.staged ? (root.solo ? 148 : 0) : root.pour ? (root.solo ? 388 : root.musicActive ? 168 : 0) : root.lineY - 500 - above.drop + dialRows.implicitHeight - dial.implicitHeight; Layout.preferredHeight: room; Layout.minimumHeight: room; Layout.maximumHeight: room }

          Item { Layout.fillHeight: true; Layout.minimumHeight: 24 }

          // Agents: as many as there is room for, each with as much as there is room for, so that nothing below slides off
          readonly property real room: height - above.drop - beneath.room - (dial.visible ? dial.implicitHeight : 0) - (noteBox.visible ? noteBox.implicitHeight + 24 : 0)
            - 32 - readings.implicitHeight - 26 - diskRow.implicitHeight - (planRow.visible ? 26 + planRow.implicitHeight : 0)
          readonly property var fit: {
            var most = Math.min(root.feed.agents.active.length, 4), free = room - 24
            var forms = [[48, 2, 3], [48, 2, 2], [48, 2, 1], [48, 1, 1], [48, 1, 0], [42, 1, 0], [36, 1, 0]] // size, lines, earlier steps
            for (var count = most; count > 0; count--)
              for (var i = 0; i < forms.length; i++) {
                var f = forms[i], each = 40 + f[1] * f[0] * 1.29 + (f[2] ? 12 + 42 * f[2] : 0)
                if (count * each + (count * 2 - 1) * 18 <= free) return { count: count, big: f[0], lines: f[1], before: f[2] }
              }
            return { count: root.note ? 0 : Math.min(most, 1), big: 36, lines: 1, before: 0 }
          }
          Repeater {
            model: ScriptModel { values: root.rows(root.feed.agents.active.slice(0, idle.fit.count)) }
            Column {
              id: agent
              required property int index
              required property string modelData
              Layout.fillWidth: true
              Layout.bottomMargin: 18
              spacing: 18
              Rectangle { visible: agent.index > 0; width: parent.width; height: 1; color: Util.alpha(root.ink, 0.14) }
              Chat {
                width: parent.width
                wall: root; now: clock.date
                about: JSON.parse(agent.modelData)[1]
                big: idle.fit.big; lines: idle.fit.lines; before: idle.fit.before
                readonly property int hidden: agent.index === idle.fit.count - 1 ? root.feed.agents.total - idle.fit.count : 0
                extra: hidden > 0 ? strings.tn("more", hidden).arg(Commons.I18n.formatNumber(hidden)) : ""
              }
            }
          }
          ColumnLayout {
            visible: root.feed.agents.active.length === 0
            Layout.fillWidth: true
            Layout.bottomMargin: 44
            spacing: 14
            Label { text: strings.t("ready"); font.pixelSize: 48; font.weight: Font.DemiBold; font.letterSpacing: -1 }
            Label { text: strings.t("readyHint"); opacity: 0.62 }
            Label {
              visible: root.feed.agents.last !== ""
              Layout.fillWidth: true
              text: strings.t("lastDone").arg(root.feed.agents.last)
              opacity: 0.62; maximumLineCount: 1; elide: Text.ElideRight
            }
          }

          // A note an agent left with `wall say`
          Rectangle {
            id: noteBox
            visible: !!root.note
            Layout.fillWidth: true
            Layout.bottomMargin: 24
            implicitHeight: noteText.implicitHeight + 44
            radius: 22
            color: root.accent
            Label {
              id: noteText
              anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 32 }
              text: root.note || ""
              color: root.paper
              font.pixelSize: text.length > 110 ? 28 : 34; font.weight: Font.DemiBold
              maximumLineCount: text.length > 110 ? 4 : 3; elide: Text.ElideRight
            }
          }

          // Machine
          Rectangle { Layout.fillWidth: true; implicitHeight: 2; color: Util.alpha(root.ink, 0.22) }
          MetricGrid {
            id: readings
            Layout.fillWidth: true
            Layout.topMargin: 30
            machine: root.feed.machine
          }
          DiskRow { id: diskRow; Layout.fillWidth: true; Layout.topMargin: 26; wall: root; disks: root.feed.machine.disks || [] }
          PlanRow { id: planRow; visible: root.plans.length > 0; Layout.fillWidth: true; Layout.topMargin: 26; wall: root; plans: root.plans }
        }

        Still { of: dial; still: idle.resting && root.calm; x: 84 + of.x - 24; y: 84 + of.y - 24 }
        Still { of: readings; still: idle.resting; x: 84 + of.x - 24; y: 84 + of.y - 24 }
        Still { of: diskRow; still: idle.resting; x: 84 + of.x - 24; y: 84 + of.y - 24 }
        Still { of: planRow; still: idle.resting && planRow.visible; x: 84 + of.x - 24; y: 84 + of.y - 24 }

        // Kept while another look is up, hidden: making it anew cost ~200 ms at each switch back.
        Loader {
          id: towerLoader
          active: root.tallLayout || !root.side
          visible: root.tallLayout || (item !== null && item.warming)
          opacity: root.tallLayout ? 1 : 0.002 // drawn once, unseen, while it warms
          anchors.fill: parent
          sourceComponent: Tower { wall: root; now: clock.date; playing: root.musicActive; solo: root.solo; position: root.livePosMs; title: root.trackTitle; artist: root.trackArtist }
        }

        // The cover, between the clock and the line, or beside the ribbons
        Rectangle { // the dimming lets a little through; not the eyes
          visible: root.strange && root.duet
          x: 280; y: 424; width: 520; height: 520; radius: 28
          color: root.paper
        }
        RoundedArt {
          x: root.look === "mercury" ? 604 : (root.tallLayout ? 84 : (1080 - width) / 2); y: root.tallLayout ? 84 : 424; width: root.tallLayout ? 392 : 520; height: width
          cornerRadius: root.tallLayout ? 10 : 28
          artUrl: root.displayArtUrl
          opacity: root.duet || (root.tallLayout && root.musicActive) ? 1 : 0
          visible: opacity > 0.01
          Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
        }

        // The line to the wall on the next monitor
        LinkLine {
          visible: root.conf.peer !== "" && (!root.musicActive || root.duet)
          y: root.lineY; width: parent.width
          total: 1080 + root.gap + 2160 - 84
          nodeX: 84 + 9
          linked: root.bonded
          progress: root.duet && root.trackLengthMs > 0 ? root.livePosMs / root.trackLengthMs : -1
          ink: root.ink; accent: root.accent; world: root.world
          cover: air.source; tint: air.fade
        }

        JobLine {
          y: root.lineY - 1; width: parent.width
          wall: root; total: root.bonded ? 1080 + root.gap + 2160 - 84 : 1080 - 84
          visible: opacity > 0.01 && !root.pour && !root.musicActive
        }

        Label { // this computer's name, level with the other's on its wall; where the date has that place, above the time
          x: 84; y: root.lineY - (root.pour ? 212 : root.tallLayout ? 96 : 500) - (root.tallLayout ? 0 : 40)
          height: 53; verticalAlignment: Text.AlignVCenter
          text: root.conf.name
          font.pixelSize: 44; font.weight: Font.Medium
          opacity: text !== "" && !root.musicActive && !jobWords.visible ? 1 : 0
          visible: opacity > 0.01
          Behavior on opacity { NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic } }
        }

        JobText { // the looks with the time at the top have no date row above the line
          id: jobWords
          x: 84; y: root.lineY - (root.pour ? 212 : 96)
          visible: shown && root.tallLayout && !root.bonded && !root.musicActive
          wall: root; active: visible; room: 912
        }

        Binding { target: root; property: "songBar"; value: root.hasLyrics ? lyricsBar : coverBar }

        // ============================================================
        // 2. HYBRID MUSIC WALL (shown only while a song is playing)
        // ============================================================
        ColumnLayout {
          anchors { fill: parent; leftMargin: 80; rightMargin: 80; topMargin: 56; bottomMargin: 64 }
          spacing: 0
          opacity: root.musicActive && !root.duet && !root.tallLayout ? 1 : 0
          visible: opacity > 0.01
          Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }

          // Expanded Architectural Clock + Date + Weather Header (no pills)
          RowLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 44
            spacing: 24

            Row {
              spacing: 14
              Label {
                text: Qt.formatTime(clock.date, "HH")
                color: root.brightInk
                font.family: root.strange ? root.serif : root.face
                font.pixelSize: 132; font.weight: Font.Bold
                font.letterSpacing: -5
                font.features: ({ "tnum": 1 })
                renderType: Text.NativeRendering
              }
              Label {
                text: Qt.formatTime(clock.date, "mm")
                color: root.ink
                font.family: root.strange ? root.serif : root.face
                font.pixelSize: 132; font.weight: Font.Thin
                font.letterSpacing: -5
                font.features: ({ "tnum": 1 })
                renderType: Text.NativeRendering
              }
            }

            Item { Layout.fillWidth: true }

            ColumnLayout {
              Layout.alignment: Qt.AlignBottom
              Layout.bottomMargin: 18
              spacing: 10

              Label {
                Layout.alignment: Qt.AlignRight
                text: clock.date.toLocaleString(Qt.locale(Commons.I18n.formatLocale), "dddd, d MMMM")
                font.pixelSize: 32; font.weight: Font.Medium; opacity: 0.78
              }

              RowLayout {
                Layout.alignment: Qt.AlignRight
                visible: !!root.feed.weather.temp
                spacing: 12
                Label {
                  text: root.feed.weather.icon || ""
                  font.family: Style.font.family; font.pixelSize: 34; color: root.accent
                }
                Label {
                  text: root.feed.weather.temp || ""
                  color: root.brightInk
                  font.pixelSize: 34; font.weight: Font.Medium; opacity: 0.90
                }
              }
            }
          }

          // Main Stage: switches smoothly between Synced/Plain Lyrics view
          // and Centered Hero Album Showcase (when lyrics aren't available)
          Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // --- 2A. Lyrics Stage (synced or plain) ---
            ColumnLayout {
              anchors.fill: parent
              spacing: 0
              opacity: root.hasLyrics ? 1 : 0
              visible: opacity > 0.01
              Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }

              // Track Header
              RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 36
                spacing: 32

                RoundedArt {
                  Layout.preferredWidth: 196
                  Layout.preferredHeight: 196
                  artUrl: root.displayArtUrl
                  cornerRadius: 22
                }

                ColumnLayout {
                  Layout.fillWidth: true
                  spacing: 10

                  Label {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    color: root.brightInk
                    font.pixelSize: 44; font.weight: Font.Bold; font.letterSpacing: -0.8
                    maximumLineCount: 2; elide: Text.ElideRight
                  }
                  Label {
                    Layout.fillWidth: true
                    visible: root.trackArtist !== ""
                    text: root.trackArtist
                    color: root.ink; opacity: 0.74
                    font.pixelSize: 29; font.weight: Font.Medium
                    maximumLineCount: 1; elide: Text.ElideRight
                  }

                  // Sleek Progress Bar
                  ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 14
                    spacing: 8

                    Rectangle {
                      Layout.fillWidth: true
                      id: lyricsBar
                      implicitHeight: 6; radius: 3
                      color: Util.alpha(root.ink, 0.16)
                      SongFill { radius: 3 }
                    }

                    RowLayout {
                      Layout.fillWidth: true
                      Label {
                        text: root.formatDuration(root.songSecond * 1000)
                        font.pixelSize: 21; opacity: 0.56
                        font.features: ({ "tnum": 1 })
                      }
                      Item { Layout.fillWidth: true }
                      Label {
                        visible: root.lyricsStatus === "plain"
                        text: strings.t("lyricsPlain")
                        font.pixelSize: 21; opacity: 0.45
                      }
                      Item { Layout.fillWidth: true }
                      Label {
                        visible: root.trackLengthMs > 0
                        text: root.formatDuration(root.trackLengthMs)
                        font.pixelSize: 21; opacity: 0.56
                        font.features: ({ "tnum": 1 })
                      }
                    }
                  }
                }
              }

              // Synced / Plain Lyrics Viewport with GPU-gliding offset & alpha edge fade
              Item {
                id: lyricsViewport
                Layout.fillWidth: true
                Layout.fillHeight: true

                readonly property real targetY: {
                  if (!root.hasLyrics || lyricsCol.children.length === 0) return 0
                  if (root.lyricsStatus === "synced") {
                    var idx = Math.max(0, Math.min(root.activeLineIndex, root.lyricsLines.length - 1))
                    var child = lyricsCol.children[idx]
                    if (!child) return 0
                    var desired = (height * 0.34) - child.y - (child.height * 0.5)
                    var minY = Math.min(0, height - lyricsCol.height - 80)
                    return Math.max(minY, Math.min(56, desired))
                  }
                  // Plain lyrics: gently pace scroll across the track duration
                  var overflow = Math.max(0, lyricsCol.height - height + 80)
                  if (overflow <= 0 || root.trackLengthMs <= 0) return 48
                  var frac = Math.min(1, Math.max(0, (root.livePosMs - 8000) / Math.max(1, root.trackLengthMs - 16000)))
                  return 48 - overflow * frac
                }

                Item {
                  anchors.fill: parent
                  clip: true

                  Column {
                    id: lyricsCol
                    width: parent.width
                    spacing: 30
                    y: lyricsViewport.targetY
                    Behavior on y {
                      NumberAnimation {
                        duration: Style.duration(260)
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Style.easeOut
                      }
                    }

                    Repeater {
                      model: root.lyricsLines

                      Column {
                        required property var modelData
                        required property int index
                        readonly property bool isSynced: root.lyricsStatus === "synced"
                        readonly property bool isActive: isSynced && index === root.activeLineIndex
                        readonly property bool isPast: isSynced && root.activeLineIndex >= 0 && index < root.activeLineIndex
                        readonly property bool isNext: isSynced && index === root.activeLineIndex + 1

                        width: lyricsCol.width
                        spacing: 8
                        readonly property real seat: y + height / 2 + lyricsViewport.targetY
                        readonly property real edge: Math.max(0, Math.min(1, seat / 70, (lyricsViewport.height - seat) / 90))
                        opacity: edge * (!isSynced ? 0.84 : (isActive ? 1.0 : (isNext ? 0.56 : (isPast ? 0.28 : 0.42))))
                        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

                        Label {
                          width: parent.width
                          text: String(modelData.text || "")
                          color: isActive ? root.brightInk : root.ink
                          font.pixelSize: isActive ? 46 : 38
                          font.weight: isActive ? Font.Bold : Font.Medium
                          font.letterSpacing: isActive ? -0.6 : -0.3
                          lineHeight: 1.24
                        }

                        Label {
                          width: parent.width
                          visible: !!modelData.rom
                          text: String(modelData.rom || "")
                          color: root.ink
                          opacity: isActive ? 0.76 : 0.55
                          font.pixelSize: isActive ? 27 : 24
                          font.weight: Font.Normal
                          lineHeight: 1.2
                        }
                      }
                    }
                  }
                }
              }
            }

            // --- 2B. Graceful Album Showcase (when lyrics aren't available or loading) ---
            ColumnLayout {
              anchors.fill: parent
              spacing: 0
              opacity: root.hasLyrics ? 0 : 1
              visible: opacity > 0.01
              Behavior on opacity { NumberAnimation { duration: Style.duration(240); easing.type: Easing.OutCubic } }

              Item { Layout.fillHeight: true; Layout.maximumHeight: 60 }

              RoundedArt {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 740
                Layout.preferredHeight: 740
                artUrl: root.displayArtUrl
                cornerRadius: 34
              }

              Label {
                Layout.fillWidth: true
                Layout.topMargin: 44
                horizontalAlignment: Text.AlignHCenter
                text: root.trackTitle
                color: root.brightInk
                font.pixelSize: 54; font.weight: Font.Bold; font.letterSpacing: -1.0
                maximumLineCount: 2; elide: Text.ElideRight
              }

              Label {
                Layout.fillWidth: true
                Layout.topMargin: 12
                visible: root.trackArtist !== ""
                horizontalAlignment: Text.AlignHCenter
                text: root.trackArtist
                color: root.ink; opacity: 0.74
                font.pixelSize: 34; font.weight: Font.Medium
                maximumLineCount: 1; elide: Text.ElideRight
              }

              ColumnLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 740
                Layout.topMargin: 36
                spacing: 12

                Rectangle {
                  Layout.fillWidth: true
                  id: coverBar
                  implicitHeight: 7; radius: 4
                  color: Util.alpha(root.ink, 0.18)
                  SongFill { radius: 4 }
                }

                RowLayout {
                  Layout.fillWidth: true
                  Label {
                    text: root.formatDuration(root.songSecond * 1000)
                    font.pixelSize: 24; opacity: 0.58
                    font.features: ({ "tnum": 1 })
                  }
                  Item { Layout.fillWidth: true }
                  Label {
                    visible: root.trackLengthMs > 0
                    text: root.formatDuration(root.trackLengthMs)
                    font.pixelSize: 24; opacity: 0.58
                    font.features: ({ "tnum": 1 })
                  }
                }
              }

              Item { Layout.fillHeight: true }
            }
          }

          // Expanded, Breathable Agent + Note + Machine Lower Section
          Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 36
            Layout.bottomMargin: 32
            implicitHeight: 2
            color: Util.alpha(root.ink, 0.16)
          }

          ColumnLayout {
            Layout.fillWidth: true
            Layout.bottomMargin: 32
            spacing: 24

            // Note if an agent left one
            Rectangle {
              visible: !!root.note
              Layout.fillWidth: true
              implicitHeight: musicNoteText.implicitHeight + 44
              radius: 22
              color: root.accent
              Label {
                id: musicNoteText
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 28 }
                text: root.note || ""
                color: root.paper
                font.pixelSize: 34; font.weight: Font.DemiBold
                maximumLineCount: 3; elide: Text.ElideRight
              }
            }

            // Up to 2 breathable active agent entries (matching idle Wall hierarchy)
            Repeater {
              model: ScriptModel { values: root.rows(root.musicChats) }
              Chat {
                required property string modelData
                Layout.fillWidth: true
                wall: root; now: clock.date
                about: JSON.parse(modelData)[1]
                big: 36; before: 0
              }
            }

            Label {
              readonly property int hiddenMusic: root.feed.agents.total - root.musicChats.length
              visible: hiddenMusic > 0
              text: strings.tn("more", hiddenMusic).arg(Commons.I18n.formatNumber(hiddenMusic))
              font.pixelSize: 25; opacity: 0.56
            }

            ColumnLayout {
              visible: root.feed.agents.active.length === 0 && !root.note
              Layout.fillWidth: true
              spacing: 10
              Label {
                text: strings.t("ready")
                color: root.brightInk; opacity: 0.9
                font.pixelSize: 38; font.weight: Font.DemiBold; font.letterSpacing: -0.6
              }
              Label {
                visible: root.feed.agents.last !== ""
                Layout.fillWidth: true
                text: strings.t("lastDone").arg(root.feed.agents.last)
                font.pixelSize: 26; opacity: 0.58
                maximumLineCount: 1; elide: Text.ElideRight
              }
            }
          }

          // Clean 4x2 System Metrics Grid with modern Material icons
          Rectangle {
            Layout.fillWidth: true
            Layout.bottomMargin: 28
            implicitHeight: 2
            color: Util.alpha(root.ink, 0.22)
          }
          MetricGrid {
            Layout.fillWidth: true
            machine: root.feed.machine
          }
          DiskRow { Layout.fillWidth: true; Layout.topMargin: 28; wall: root; disks: root.feed.machine.disks || [] }
          PlanRow { visible: root.plans.length > 0; Layout.fillWidth: true; Layout.topMargin: 28; wall: root; plans: root.plans }
        }
      }
      } // the wall as it always is

      Loader {
        id: gaming
        active: !root.side && (root.game.state !== "home" || root.gameShown)
        width: 1080; height: 1920
        scale: panel.unit; transformOrigin: Item.TopLeft
        sourceComponent: Arcade { wall: root; game: root.game; now: clock.date; plain: usual; cover: air.source; tint: air.fade }
      }
    }
  }
}

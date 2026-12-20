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
  // focused workspace has been wrong after a restart, and the wall stayed away.
  property int windows: 0
  readonly property bool shown: windows === 0
  Process {
    id: askWindows
    running: true
    command: ["hyprctl", "activeworkspace", "-j"]
    stdout: StdioCollector { onStreamFinished: try { root.windows = JSON.parse(text).windows || 0 } catch (error) {} }
    onExited: if (askAgain.due) askAgain.restart()
  }
  Timer {
    id: askAgain
    property bool due: false
    interval: 20
    onTriggered: if (!askWindows.running) { due = false; askWindows.running = true }
  }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (["workspace", "focusedmon", "openwindow", "closewindow", "movewindow"].indexOf(event.name) < 0) return
      askAgain.due = true
      askAgain.restart()
    }
  }

  // ~/.config/omarchy/wall.json pairs this wall with the one on the next
  // monitor: {"role": "main"|"side", "name", "peerName", "listen", "peer",
  // "port", "drop"}. Without it, this is a main wall on its own.
  property var conf: {
    var base = { role: "main", name: "", peerName: "", listen: "", peer: "", port: 7667, drop: 299, fps: 30, fast: 60, look: "calm" }
    try { return Object.assign(base, JSON.parse(confFile.text())) } catch (error) { return base }
  }
  FileView { id: confFile; path: Quickshell.env("WALL_CONF") || Quickshell.env("HOME") + "/.config/omarchy/wall.json"; blockLoading: true; printErrors: false; watchChanges: true; onFileChanged: reload() }
  readonly property bool side: conf.role === "side"
  readonly property real lineY: 1176 // where the line between the walls crosses the main one
  readonly property real gap: 54     // between the two pictures, in the same units

  property var link: ({ linked: false, ms: 0, shown: false, busy: 0, waiting: 0, look: "", news: null, music: null })
  // "calm" is the painting, "eyes" the strange one. The main wall decides for
  // both; the side keeps the last it was told.
  property string told: ""
  readonly property string look: side && told ? told : conf.look
  readonly property bool strange: look === "eyes"
  // Together with the other machine. Wi-Fi may stumble for a moment; only when
  // it stays silent does this wall go back to standing on its own.
  property bool bonded: false
  onLinkChanged: {
    if (link.look) told = link.look
    if (link.linked) { apart.stop(); bonded = true }
    else if (bonded && !apart.running) apart.start()
  }
  Timer { id: apart; interval: 6000; onTriggered: root.bonded = false }
  readonly property string linkState: JSON.stringify({
    shown: shown,
    busy: feed.agents.total,
    waiting: feed.agents.active.filter(function(chat) { return chat.waiting }).length,
    look: side ? "" : look,
    news: world.mine,
    music: musicActive ? {
      title: trackTitle, artist: trackArtist, art: displayArtUrl, length: trackLengthMs, playing: playerIsPlaying,
      began: Math.round(anchorWallMs - anchorPosMs), at: playerIsPlaying ? 0 : livePosMs,
      lyrics: hasLyrics ? lyricsStatus : "", lines: hasLyrics ? lyricsLines : []
    } : null
  })
  // Both walls are up, so a song is shown across the two of them. On its own,
  // the main wall shows all of it.
  readonly property bool duet: musicActive && link.linked && link.shown
  readonly property bool songAcross: side ? link.music !== null && link.shown : duet
  property var songBar: null // the progress bar in view on the main wall
  readonly property bool songLight: side ? link.music !== null : musicActive
  onLinkStateChanged: if (linkProcess.running) linkProcess.write(linkState + "\n")
  Process {
    id: linkProcess
    running: root.conf.peer !== ""
    stdinEnabled: true
    command: ["python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("link.py")).replace("file://", ""))]
      .concat(root.conf.listen ? ["listen", root.conf.listen, String(root.conf.port), root.conf.peer] : ["call", root.conf.peer, String(root.conf.port)])
    onStarted: write(root.linkState + "\n")
    stdout: SplitParser {
      onRead: function(line) {
        try {
          var message = JSON.parse(line)
          if (message.beats) message.beats.forEach(world.hear)
          else root.link = message
        } catch (error) { console.warn("wall: bad link line") }
      }
    }
    onExited: {
      root.link = { linked: false, ms: 0, shown: false, busy: 0, waiting: 0, look: "", news: null, music: null }
      linkRetry.start()
    }
  }
  Timer { id: linkRetry; interval: 10000; onTriggered: if (root.conf.peer !== "") linkProcess.running = true }

  function send(message) { if (linkProcess.running) linkProcess.write(JSON.stringify(message) + "\n") }
  readonly property alias world: world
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

  // Colors picked from the painting, not from the theme
  // Several chats, or a note, leave one line of detail for each chat.
  readonly property bool compact: feed.agents.active.length > (feed.note ? 0 : 2)
  readonly property var chats: feed.agents.active.slice(0, feed.note ? 1 : feed.agents.total > 4 ? 3 : 4)
  // Rows for a ScriptModel, which makes again only those that differ: most
  // news changes one reading, not every text on the wall.
  function rows(list) { return list.map(function(row, index) { return JSON.stringify([index, row]) }) }
  readonly property var musicChats: feed.agents.active.slice(0, feed.note ? 1 : 2)

  readonly property color ink: strange ? "#e6dfea" : "#d3cbb8"
  readonly property color brightInk: strange ? "#fbf7ff" : "#f5efe2"
  readonly property color paper: strange ? "#060409" : "#12100e"
  readonly property color accent: strange ? "#c8ee4a" : "#c9a45c"

  // The strange clock's typefaces, sixteen that should never meet
  readonly property var faceFiles: ["AbrilFatface", "BowlbyOne", "Monoton", "UnifrakturCook", "BungeeShade", "Nosifer", "Shrikhand", "RubikWetPaint", "Chango", "PressStart2P", "Ewert", "FascinateInline", "Bangers", "Syne", "Chonburi", "Modak"]
  readonly property var mad: ["#f4ecd8", "#f4ecd8", "#c8ee4a", "#f4ecd8", "#ff6a4a", "#f4ecd8", "#58d8f0", "#ffbf38"]
  Instantiator {
    id: faceLoaders
    model: root.strange ? root.faceFiles : []
    FontLoader { required property string modelData; source: Qt.resolvedUrl("fonts/" + modelData + ".ttf") }
    onObjectAdded: function(index, object) { root.facesReady++ }
    onObjectRemoved: function(index, object) { root.facesReady = 0 }
  }
  property int facesReady: 0
  function faceAt(index) { var one = facesReady > index ? faceLoaders.objectAt(index) : null; return one && one.status === FontLoader.Ready ? one.font.family : face }
  function weightAt(index) { var one = facesReady > index ? faceLoaders.objectAt(index) : null; return one && one.status === FontLoader.Ready ? one.font.weight : Font.Bold }
  function roll(n) {
    var v = (n ^ 0x5bd1e995) >>> 0
    v = Math.imul(v ^ (v >>> 15), 0x2c1b3c6d) >>> 0
    v = Math.imul(v ^ (v >>> 12), 0x297a2d39) >>> 0
    return (v ^ (v >>> 15)) & 0x3fffffff
  }
  readonly property string face: "Adwaita Sans"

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

  // Keep the music view steady for 4s across brief track-change pauses so
  // skipping songs never flickers back to the idle clock and lyrics start
  // fetching the instant MPRIS metadata arrives (while audio is still buffering).
  property bool pauseHold: false
  Timer {
    id: pauseHoldTimer
    interval: 4000
    onTriggered: root.pauseHold = false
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
  readonly property string mprisArtUrl: musicPlayer ? String(musicPlayer.trackArtUrl || "") : ""
  readonly property int trackLengthMs: musicPlayer && musicPlayer.length > 0 ? Math.round(musicPlayer.length * 1000) : 0
  readonly property string trackKey: musicActive ? (trackTitle + "\u001f" + trackArtist + "\u001f" + Math.round(trackLengthMs / 5000)) : ""

  // Lyrics state fetched once per track by lyrics.py
  property string lyricsTrackKey: ""
  property string lyricsStatus: "none"   // "loading" | "synced" | "plain" | "none"
  property var lyricsLines: []
  property string lyricsCover: ""
  readonly property bool hasLyrics: (lyricsStatus === "synced" || lyricsStatus === "plain") && lyricsLines.length > 0
  readonly property string displayArtUrl: lyricsCover || mprisArtUrl

  // Smooth local playback position clock anchored to MPRIS
  property double anchorPosMs: 0
  property double anchorWallMs: 0
  property int livePosMs: 0
  readonly property int songSecond: Math.floor(livePosMs / 1000) // the texts change only with this

  function syncPosition(force) {
    if (!musicPlayer) return
    var reported = Math.max(0, Math.round((musicPlayer.position || 0) * 1000))
    var now = Date.now()
    if (force || Math.abs(reported - livePosMs) > 650) {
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
    if (lyricsStatus !== "synced" || lyricsLines.length === 0) return -1
    var target = livePosMs + 250
    var lines = lyricsLines // read once, this runs for every frame
    var idx = -1
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].at <= target) idx = i
      else break
    }
    return idx
  }

  function updateLyricsForTrack() {
    if (!musicActive || !trackKey) {
      lyricsProcess.running = false
      lyricsTrackKey = ""
      lyricsStatus = "none"
      lyricsLines = []
      lyricsCover = ""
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
        String(Math.round(trackLengthMs / 1000))
      ]
      lyricsProcess.running = true
    }
  }

  Component.onCompleted: {
    if (playerIsPlaying) pauseHold = true
    updateLyricsForTrack()
  }
  onTrackKeyChanged: updateLyricsForTrack()

  onPlayerIsPlayingChanged: {
    if (playerIsPlaying) {
      pauseHoldTimer.stop()
      pauseHold = true
      syncPosition(true)
    } else if (pauseHold) {
      pauseHoldTimer.restart()
    }
  }

  onMusicActiveChanged: {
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
      if (code !== 0 && root.lyricsStatus === "loading") {
        root.lyricsLines = []
        root.lyricsStatus = "none"
      }
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  SystemClock { id: clock; precision: SystemClock.Minutes }

  Process {
    id: feedProcess
    running: root.shown
    command: ["python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("feed.py")).replace("file://", ""))]
    stdout: SplitParser {
      onRead: function(line) {
        try { root.feed = JSON.parse(line) } catch (error) { console.warn("wall: bad feed line") }
      }
    }
    onExited: if (root.shown) retry.start()
  }
  Timer { id: retry; interval: 10000; onTriggered: if (root.shown) feedProcess.running = true }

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

    Rectangle {
      anchors.fill: parent
      visible: artImg.status !== Image.Ready
      radius: artBox.cornerRadius
      color: artBox.fallbackFill
      border.width: 1
      border.color: Util.alpha(root.ink, 0.16)
    }

    Image {
      id: artImg
      source: artBox.artUrl
      sourceSize: Qt.size(Math.max(256, Math.round(artBox.width)), Math.max(256, Math.round(artBox.height)))
      asynchronous: true
      smooth: true
      visible: false
    }

    ShaderEffect {
      anchors.fill: parent
      visible: artImg.status === Image.Ready
      property var src: artImg
      property real radius: artBox.cornerRadius
      property vector2d size: Qt.vector2d(width, height)
      property vector2d uvScale: {
        var iw = artImg.implicitWidth, ih = artImg.implicitHeight
        if (iw <= 0 || ih <= 0 || width <= 0 || height <= 0) return Qt.vector2d(1, 1)
        var ia = iw / ih, ba = width / height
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

  component MetricGrid: Grid {
    id: mgrid
    property var machine: ({})
    columns: 5
    columnSpacing: 20
    rowSpacing: 24

    readonly property real cell: Math.floor((width - columnSpacing * 4) / 5)
    readonly property var items: {
      var m = machine || {}
      var spk = m.speaker
      return [
        {
          icon: "\u{F0EE0}",
          label: strings.t("cpu"),
          value: m.cpu !== undefined && m.cpu !== null ? Commons.I18n.formatNumber(m.cpu) + "%" : "—",
          heat: m.temp,
          alert: m.cpu >= 85
        },
        {
          icon: "\u{F08AE}",
          label: strings.t("gpu"),
          value: m.gpu !== undefined && m.gpu !== null ? Commons.I18n.formatNumber(m.gpu) + "%" : "—",
          heat: m.gpu_temp,
          alert: m.gpu >= 90
        },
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
        },
        {
          icon: "\u{F0A35}",
          label: strings.t("diskUsed"),
          value: m.disk_used !== undefined ? Commons.I18n.formatNumber(m.disk_used) + "%" : "—",
          alert: m.disk_used >= 90
        },
        {
          icon: "\u{F02CA}",
          label: strings.t("disk"),
          value: m.disk_free !== undefined && m.disk_free !== null ? Commons.I18n.formatNumber(m.disk_free) + " GB" : "—",
          alert: m.disk_free !== undefined && m.disk_free !== null && m.disk_free < 10
        },
        {
          icon: "\u{F0150}",
          label: strings.t("uptime"),
          value: m.uptime || "—",
          alert: false
        },
        {
          icon: "\u{F006F}",
          label: strings.t("backup"),
          value: root.day(m.backup),
          alert: false
        },
        {
          icon: "\u{F06B0}",
          label: strings.t("update"),
          value: root.day(m.update),
          alert: false
        }
      ].concat(spk ? [{
        icon: "\u{F09A2}",
        label: String(spk.name || ""),
        value: Commons.I18n.formatNumber(spk.pct) + "%",
        alert: spk.pct <= 15
      }] : [])
    }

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
            color: reading.alert ? Commons.Color.urgent : root.accent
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
            color: reading.alert ? Commons.Color.urgent : root.brightInk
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
            color: reading.heat >= 95 ? Commons.Color.urgent : root.ink
            opacity: reading.heat >= 95 ? 1 : 0.7
            font.pixelSize: 29
            font.weight: Font.Medium
            font.features: ({ "tnum": 1 })
          }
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
      visible: root.shown
      color: root.paper
      surfaceFormat.opaque: true
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "acephos-wall"
      WlrLayershell.layer: WlrLayer.Top
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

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
        art: root.musicActive ? root.displayArtUrl : ""
        on: root.musicActive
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
            shade: !root.musicActive ? Qt.vector4d(0.0, 0.12, 1, 1) : root.duet ? Qt.vector4d(0.10, 0.22, 1, 1) : Qt.vector4d(0.62, 0.72, 1, 1)
            stops: Qt.vector4d(0.46, 0.67, root.world.dim, air.fade)
          }
          Effect {
            id: calm
            visible: !root.strange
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
            visible: !root.strange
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
        opacity: !root.side && root.duet ? 1 : 0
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
          opacity: root.musicActive && !root.duet ? 0 : 1
          visible: opacity > 0.01
          Behavior on opacity { NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic } }

          // Clock
          Item { id: above; readonly property real drop: (root.lineY - 500) * (1 - clockLift.value); Layout.preferredHeight: drop; Layout.minimumHeight: drop; Layout.maximumHeight: drop }
          Item {
            id: dial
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
              Row {
                visible: root.strange
                spacing: 8
                Repeater {
                  model: 4
                  Misfit {
                    required property int index
                    wall: root; width: 222; height: 310
                    text: Qt.formatTime(clock.date, "HHmm")[index]
                    deal: Math.floor(clock.date.getTime() / 60000) * 4 + index
                  }
                }
              }
              RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 20
                Label {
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
          Item { readonly property real room: root.lineY - 500 - above.drop + dialRows.implicitHeight - dial.implicitHeight; Layout.preferredHeight: room; Layout.minimumHeight: room; Layout.maximumHeight: room }

          Item { Layout.fillHeight: true; Layout.minimumHeight: 66 }

          // Agents
          Repeater {
            model: ScriptModel { values: root.rows(root.chats) }
            ColumnLayout {
              id: agent
              required property string modelData
              readonly property var chat: JSON.parse(modelData)[1]
              readonly property int minutes: Math.max(0, Math.floor((clock.date - new Date(chat.started)) / 60000))
              readonly property int stepCount: root.compact ? 1 : root.chats.length > 1 ? 2 : 4
              Layout.fillWidth: true
              Layout.bottomMargin: root.compact ? 18 : 44
              spacing: root.compact ? 6 : 14

              RowLayout {
                spacing: 18
                Rectangle {
                  implicitWidth: 18; implicitHeight: 18; radius: 9
                  color: agent.chat.waiting ? Commons.Color.urgent : root.accent
                }
                Label {
                  text: strings.t(agent.chat.waiting ? "waiting" : "working").arg(agent.chat.title)
                  color: agent.chat.waiting ? Commons.Color.urgent : root.accent
                  font.weight: Font.DemiBold
                }
                Label {
                  text: agent.minutes < 1 ? strings.t("justStarted") : strings.tn("elapsed", agent.minutes).arg(Commons.I18n.formatNumber(agent.minutes))
                  opacity: 0.6
                }
              }
              Label {
                Layout.fillWidth: true
                text: agent.chat.steps[0] || strings.t("starting")
                font.pixelSize: root.compact ? 36 : 48; font.weight: Font.DemiBold; font.letterSpacing: -1
                maximumLineCount: root.chats.length > 1 || root.feed.note ? 1 : 2; elide: Text.ElideRight
              }
              Repeater {
                model: agent.chat.steps.slice(1, agent.stepCount)
                Label {
                  required property string modelData
                  required property int index
                  Layout.fillWidth: true
                  text: modelData
                  opacity: 0.62 - index * 0.14
                  maximumLineCount: 1; elide: Text.ElideRight
                }
              }
            }
          }
          Label {
            readonly property int hidden: root.feed.agents.total - root.chats.length
            visible: hidden > 0
            Layout.bottomMargin: 30
            text: strings.tn("more", hidden).arg(Commons.I18n.formatNumber(hidden))
            opacity: 0.6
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
            visible: !!root.feed.note
            Layout.fillWidth: true
            Layout.bottomMargin: 44
            implicitHeight: noteText.implicitHeight + 72
            radius: 28
            color: root.accent
            Label {
              id: noteText
              anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 40 }
              text: root.feed.note || ""
              color: root.paper
              font.pixelSize: text.length > 110 ? 32 : 42; font.weight: Font.DemiBold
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
        }

        Still { of: dial; still: idle.resting; x: 84 + of.x - 24; y: 84 + of.y - 24 }
        Still { of: readings; still: idle.resting; x: 84 + of.x - 24; y: 84 + of.y - 24 }

        // The cover, between the clock and the line
        RoundedArt {
          x: (1080 - width) / 2; y: 424; width: 520; height: 520
          cornerRadius: 28
          artUrl: root.musicActive ? root.displayArtUrl : ""
          opacity: root.duet ? 1 : 0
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
        }

        Binding { target: root; property: "songBar"; value: root.hasLyrics ? lyricsBar : coverBar }

        // ============================================================
        // 2. HYBRID MUSIC WALL (shown only while a song is playing)
        // ============================================================
        ColumnLayout {
          anchors { fill: parent; leftMargin: 80; rightMargin: 80; topMargin: 56; bottomMargin: 64 }
          spacing: 0
          opacity: root.musicActive && !root.duet ? 1 : 0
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
                font.pixelSize: 132; font.weight: Font.Bold
                font.letterSpacing: -5
                font.features: ({ "tnum": 1 })
                renderType: Text.NativeRendering
              }
              Label {
                text: Qt.formatTime(clock.date, "mm")
                color: root.ink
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
              visible: !!root.feed.note
              Layout.fillWidth: true
              implicitHeight: musicNoteText.implicitHeight + 44
              radius: 22
              color: root.accent
              Label {
                id: musicNoteText
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 28 }
                text: root.feed.note || ""
                color: root.paper
                font.pixelSize: 34; font.weight: Font.DemiBold
                maximumLineCount: 3; elide: Text.ElideRight
              }
            }

            // Up to 2 breathable active agent entries (matching idle Wall hierarchy)
            Repeater {
              model: ScriptModel { values: root.rows(root.musicChats) }
              ColumnLayout {
                id: mAgent
                required property string modelData
                readonly property var chat: JSON.parse(modelData)[1]
                readonly property int minutes: Math.max(0, Math.floor((clock.date - new Date(chat.started)) / 60000))
                Layout.fillWidth: true
                spacing: 8

                RowLayout {
                  spacing: 14
                  Rectangle {
                    implicitWidth: 16; implicitHeight: 16; radius: 8
                    color: mAgent.chat.waiting ? Commons.Color.urgent : root.accent
                  }
                  Label {
                    text: strings.t(mAgent.chat.waiting ? "waiting" : "working").arg(mAgent.chat.title)
                    color: mAgent.chat.waiting ? Commons.Color.urgent : root.accent
                    font.pixelSize: 28; font.weight: Font.DemiBold
                  }
                  Label {
                    text: mAgent.minutes < 1 ? strings.t("justStarted") : strings.tn("elapsed", mAgent.minutes).arg(Commons.I18n.formatNumber(mAgent.minutes))
                    font.pixelSize: 26; opacity: 0.56
                  }
                }

                Label {
                  Layout.fillWidth: true
                  text: mAgent.chat.steps[0] || strings.t("starting")
                  color: root.brightInk; opacity: 0.92
                  font.pixelSize: 36; font.weight: Font.DemiBold; font.letterSpacing: -0.6
                  maximumLineCount: 1; elide: Text.ElideRight
                }
              }
            }

            Label {
              readonly property int hiddenMusic: root.feed.agents.total - root.musicChats.length
              visible: hiddenMusic > 0
              text: strings.tn("more", hiddenMusic).arg(Commons.I18n.formatNumber(hiddenMusic))
              font.pixelSize: 25; opacity: 0.56
            }

            ColumnLayout {
              visible: root.feed.agents.active.length === 0 && !root.feed.note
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
        }
      }
    }
  }
}

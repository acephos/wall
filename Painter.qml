import QtQuick
import Quickshell.Io

// The ribbons are drawn by a program of their own, `bin/paint` (see paint/): a
// picture as large as the monitor, right behind this window, which then shows
// only the words. This tells it what happens. Until its first picture is up,
// and if it ever fails, the ribbons of shaders/ stand in.
Item {
  id: painter
  required property var wall
  readonly property var world: wall.world
  readonly property bool wanted: wall.pour && wall.shown && !wall.gameFull && wall.monitor !== "" && wall.conf.paint === true
  property bool ready: false   // its first picture is on the monitor
  property bool lifted: false  // this window goes over it, now that there is one
  property bool up: false      // and can be seen through

  readonly property var music: wall.side ? (wall.link.linked ? wall.link.music : null) : null
  readonly property bool song: wall.songLight
  readonly property bool playing: wall.side ? !!(music && music.playing) : wall.playerIsPlaying
  readonly property bool open: wall.side ? wall.link.shown && music !== null && music.lyrics === "synced" && music.lines.length > 0
                                         : wall.duet && wall.hasLyrics
  readonly property real length: wall.side ? (music ? music.length : 0) : wall.trackLengthMs
  readonly property real reach: wall.songAcross || wall.side ? 2912 : 905
  readonly property string art: wall.side ? (music ? music.art || "" : "") : wall.displayArtUrl
  readonly property double turnAt: wall.side ? (music ? music.artAt || 0 : 0) : wall.artAt
  readonly property int rate: song ? wall.conf.fast : wall.conf.fps
  property string kept: ""     // the cover as a small file, and which one it is
  property string keptArt: ""

  function say(line) { if (program.running) program.write(line + "\n") }
  // A picture is shown some 25 ms after this window would have worked it out, and is worked out for that moment
  function hear(frame) { if (up) say("beat " + (frame.at + world.lag + 25).toFixed(1) + " " + frame.beat.join(" ")) }
  function place() { say("head " + (world.position * reach).toFixed(1) + " " + (playing && length > 0 ? reach / length : 0).toFixed(6) + " " + wall.now().toFixed(0)) }
  function cover(at) { if (kept !== "" && keptArt === art) say("cover " + at.toFixed(0) + " " + kept) }
  function state() {
    say("clock " + (wall.side ? wall.skew : 0).toFixed(2))
    say("rate " + rate)
    say("song " + (song ? 1 : 0) + "\nopen " + (open ? 1 : 0) + "\nalarm " + (world.alarm > 0.5 ? 1 : 0))
    place()
  }
  onSongChanged: { state(); say("lit " + (song ? 1 : 0)) }
  onOpenChanged: state()
  onPlayingChanged: state()
  onLengthChanged: place()
  onReachChanged: place()
  onTurnAtChanged: if (turnAt > 0) cover(turnAt)
  onWantedChanged: if (!wanted) { up = false; ready = false; lifted = false }
  Connections { target: painter.wall; function onSkewChanged() { painter.say("clock " + painter.wall.skew.toFixed(2)) } }
  Connections { target: painter.world; function onAlarmChanged() { if (painter.world.alarm === 0 || painter.world.alarm === 1) painter.say("alarm " + painter.world.alarm) } }
  Timer { interval: 500; repeat: true; running: painter.ready && painter.song; onTriggered: painter.place() }

  Process {
    id: program
    running: painter.wanted && !again.running
    stdinEnabled: true
    // On the chip the desktop itself draws with, whichever this window was given
    environment: ({ __EGL_VENDOR_LIBRARY_FILENAMES: null, __NV_PRIME_RENDER_OFFLOAD: null, __GLX_VENDOR_LIBRARY_NAME: null })
    command: [painter.wall.helper.replace(/wall$/, "paint"), "wall", painter.wall.monitor, painter.wall.side ? String(painter.wall.conf.drop) : "tall", painter.wall.conf.chip || "/dev/dri/renderD128"]
    stdout: SplitParser {
      onRead: function(line) {
        if (line !== "up") return
        painter.state()
        if (painter.song) { painter.cover(0); painter.say("lit 1") }
        painter.ready = true
        painter.lifted = true
        settle.restart()
      }
    }
    stderr: SplitParser { onRead: function(line) { console.warn("wall: paint: " + line) } }
    onExited: { painter.ready = false; painter.up = false; painter.lifted = false; again.restart() }
  }
  Timer { id: again; interval: 4000 }
  Timer { id: settle; interval: 250; onTriggered: if (painter.ready) { painter.lifted = false; painter.up = true } }

  // The next cover, small, out of sight at the window's edge, and then as a file
  Item {
    id: strip
    x: -80; width: 64; height: 64; clip: true
    Image {
      y: -23; width: 64; height: 110
      source: painter.wanted ? painter.art : ""
      sourceSize: Qt.size(544, 544)
      asynchronous: true; smooth: true; mipmap: true
      onStatusChanged: if (status === Image.Ready) strip.keep()
    }
    property int turn: 0
    function keep() {
      var url = painter.art, path = painter.wall.runtime + "/acephos-wall-cover-" + (turn = (turn + 1) % 4) + ".ppm"
      strip.grabToImage(function(shot) {
        if (url !== painter.art || !shot.saveToFile(path)) return
        painter.kept = path
        painter.keptArt = url
        if (painter.turnAt > 0) painter.cover(painter.turnAt)
      }, Qt.size(64, 64))
    }
  }
}

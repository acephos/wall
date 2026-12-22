import QtQuick

// What JobLine shows, in words: the job that has run the longest, or for a minute the one that failed.
Row {
  id: work
  property var wall: null
  property bool active: true
  property real room: 0 // where it is narrow: how wide it may be
  readonly property var job: wall.job
  readonly property bool shown: job !== null || wall.failed !== ""
  property int ran: 0
  function duration(ms) {
    var seconds = Math.floor(ms / 1000)
    return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0")
  }
  visible: shown
  spacing: 26
  Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: work.active && work.job !== null; onTriggered: work.ran = Math.max(0, work.wall.now() - work.job.began) }

  component Words: Text {
    textFormat: Text.PlainText
    color: work.wall.ink
    font.family: work.wall.face
    font.pixelSize: 34
    anchors.baseline: doing.baseline
    opacity: 0.62
  }
  Words {
    id: doing
    anchors.baseline: undefined
    text: work.job ? work.wall.t(["building", "testing", "rendering"].indexOf(work.job.kind) < 0 ? "running" : work.job.kind).arg(work.job.name) : work.wall.t("failed").arg(work.wall.failed)
    color: work.job ? work.wall.brightInk : work.wall.alert
    font.pixelSize: 44; font.weight: Font.Medium; opacity: 1
    width: work.room > 0 ? Math.min(implicitWidth, work.room - (took.visible ? took.implicitWidth + work.spacing : 0)) : implicitWidth
    elide: Text.ElideRight
  }
  Words {
    id: took
    visible: work.job !== null
    text: !work.job ? "" : work.job.expect > 0 ? work.room > 0 ? work.duration(work.ran) + " / " + work.duration(work.job.expect) : work.wall.t("ofAbout").arg(work.duration(work.ran)).arg(work.duration(work.job.expect)) : work.duration(work.ran)
    font.features: ({ "tnum": 1 })
  }
  Words {
    visible: work.room === 0 && work.wall.jobs.length > 1
    text: work.wall.tn("more", work.wall.jobs.length - 1)
  }
}

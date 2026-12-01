import QtQuick
import Quickshell.Io
import "../lib/Timers.js" as Timers

// There is one clock and writer for all of Loupe's bars.
Item {
  id: root

  required property string statePath
  property bool soundEnabled: true
  property bool ready: false
  property string error: ""
  property var entries: []
  property double now: Date.now()
  signal elapsed(var timers)

  function add(kind, label, at, length) {
    if (!ready || entries.length >= Timers.maxTimers || at <= Date.now()) return
    var id
    do { id = Timers.id() } while (entries.some(function(entry) { return entry.id === id }))
    replace(entries.concat([{ id: id, kind: kind, label: label, at: at, len: length }]))
  }

  function cancel(id) {
    if (!ready) return
    var remaining = entries.filter(function(entry) { return entry.id !== id })
    if (remaining.length !== entries.length) replace(remaining)
  }

  function replace(next) {
    entries = next
    timerFile.setText(JSON.stringify(entries) + "\n")
  }

  function tick() {
    now = Date.now()
    var result = Timers.partition(entries, now)
    if (!result.due.length) return
    replace(result.remaining)
    elapsed(result.due)
    if (soundEnabled && !chime.running) chime.running = true
  }

  FileView {
    id: timerFile
    path: root.statePath
    printErrors: false
    atomicWrites: true
    blockWrites: true
    onLoaded: {
      try {
        root.entries = Timers.readTimers(text())
        root.ready = true
      } catch (error) {
        root.error = qsTr("Could not read saved timers.")
      }
    }
    onLoadFailed: error => {
      if (error === FileViewError.FileNotFound) root.ready = true
      else root.error = qsTr("Could not read saved timers.")
    }
    onSaved: root.error = ""
    onSaveFailed: root.error = qsTr("Could not save timers.")
  }

  Timer {
    interval: 1000
    repeat: true
    running: root.ready && root.entries.length > 0
    triggeredOnStart: true
    onTriggered: root.tick()
  }

  Process {
    id: chime
    command: ["pw-play", "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]
  }
}

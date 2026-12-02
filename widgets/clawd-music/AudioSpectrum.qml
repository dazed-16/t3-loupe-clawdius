import QtQuick
import Quickshell.Io
import qs.Commons

Item {
  id: root

  property var widgets: []
  property var levels: []
  readonly property bool active: !Style.reduceMotion && widgets.some(function(widget) {
    return widget && widget.visible && widget.showLabel && widget.playing
  })

  function registerWidget(widget) {
    if (widgets.indexOf(widget) < 0) widgets = widgets.concat([widget])
  }

  function unregisterWidget(widget) {
    widgets = widgets.filter(function(item) { return item && item !== widget })
  }

  function consume(line) {
    if (!active || line.length > 20 || !/^(?:\d{1,3};){5}$/.test(line)) return
    levels = line.slice(0, -1).split(";").map(function(value) { return Math.min(100, Number(value)) / 100 })
  }

  onActiveChanged: if (!active) levels = []

  Process {
    running: root.active
    command: ["cava", "-p", decodeURIComponent(Qt.resolvedUrl("cava.conf").toString().replace(/^file:\/\//, ""))]
    stdout: SplitParser { onRead: line => root.consume(line) }
    onExited: root.levels = []
  }
}

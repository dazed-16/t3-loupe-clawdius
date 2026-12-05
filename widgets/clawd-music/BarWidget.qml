import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../dazed-16.t3-loupe-clawdius/components" as Loupe
import "../dazed-16.t3-loupe-clawdius/lib/Music.js" as Music
import "../dazed-16.t3-loupe-clawdius/lib/Palette.js" as Palette

Ui.BarWidget {
  id: root
  moduleName: "dazed-16.clawd-music"

  readonly property var spotify: Mpris.players ? Music.selectMusicPlayer(Mpris.players.values) : null
  readonly property bool playing: !!(spotify && spotify.isPlaying)
  readonly property string title: spotify ? Music.metadata(spotify.trackTitle, 120) : ""
  readonly property string artist: spotify ? Music.metadata(spotify.trackArtist, 100) : ""
  readonly property bool collapsed: setting("collapsed", false) === true
  readonly property bool showLabel: !vertical && !collapsed && title !== ""
  readonly property int savedWidth: clampWidth(Number(setting("labelWidth", 240)) || 240)
  property int pendingWidth: 0
  readonly property var window: QsWindow.window
  readonly property var screen: window ? window.screen : null
  readonly property real screenLimit: screen ? Math.max(Style.space(120), screen.width * 0.29) : Style.space(360)
  readonly property real labelWidth: showLabel ? Math.min(screenLimit, Style.space(pendingWidth || savedWidth)) : 0
  readonly property bool resizeFromLeft: fixedEdge === "end"
  readonly property real edgeWidth: Style.space(10)
  readonly property var spectrum: bar && bar.shell && typeof bar.shell.serviceFor === "function"
    ? bar.shell.serviceFor(moduleName) : null
  property var registeredSpectrum: null
  readonly property color meterColor: Palette.ensureContrast(Commons.Color.accent, Commons.Color.background, 3)

  onSpectrumChanged: {
    if (registeredSpectrum) registeredSpectrum.unregisterWidget(root)
    registeredSpectrum = spectrum
    if (registeredSpectrum) registeredSpectrum.registerWidget(root)
  }
  Component.onDestruction: if (registeredSpectrum) registeredSpectrum.unregisterWidget(root)

  visible: setting("mode", "always") !== "playing" || playing
  implicitWidth: visible ? control.implicitWidth : 0
  implicitHeight: visible ? control.implicitHeight : 0

  function clampWidth(value) {
    return Math.max(120, Math.min(360, Math.round(value)))
  }
  function saveSetting(key, value) {
    Util.execArgv(["omarchy", "bar", "set", moduleName, key, JSON.stringify(value), "--json"])
  }
  function changeVolume(delta) {
    if (!delta || !spotify || !spotify.canControl || !spotify.volumeSupported) return
    var volume = Math.round((spotify.volume + delta / 2400) * 1000) / 1000
    spotify.volume = Math.max(0, Math.min(1, volume))
  }

  onSavedWidthChanged: if (savedWidth === pendingWidth && !resizeEdge.pressed) {
    pendingWidth = 0
    clearPreview.stop()
  }

  Timer {
    id: clearPreview
    interval: 2200
    onTriggered: root.pendingWidth = 0
  }

  // The native bar handles left-drag on the whole slot. Put only the resize
  // handle in front of that surface so the rest of the widget can still move.
  MouseArea {
    id: resizeEdge
    objectName: "clawdMusicResizeEdge"
    parent: root.window ? root.window.contentItem : root
    z: 100
    visible: root.visible && root.showLabel && root.width > 0 && root.height > 0
    width: root.edgeWidth
    height: root.height
    x: origin.x + (root.resizeFromLeft ? 0 : root.width - width)
    y: origin.y
    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    preventStealing: true
    cursorShape: Qt.SizeHorCursor

    // Include ancestor positions so the input area follows native bar layout
    // changes and resizing, including widgets next to a centered section.
    readonly property point origin: {
      var x = 0, y = 0
      for (var item = root; item && item !== parent; item = item.parent) {
        x += item.x
        y += item.y
      }
      return Qt.point(x, y)
    }
    property real startPointer: 0
    property real startWidth: 0
    property bool moved: false

    onPressed: mouse => {
      clearPreview.stop()
      startPointer = mapToItem(null, mouse.x, mouse.y).x
      startWidth = root.labelWidth / Style.spaceReal(1)
      moved = false
    }
    onPositionChanged: mouse => {
      if (!pressed) return
      var delta = mapToItem(null, mouse.x, mouse.y).x - startPointer
      if (!moved && Math.abs(delta) < 1) return
      moved = true
      var scale = Style.spaceReal(1)
      var direction = root.resizeFromLeft ? -1 : root.fixedEdge === "center" ? 2 : 1
      var limit = Math.min(360, Math.round(root.screenLimit / scale))
      root.pendingWidth = Math.min(limit, root.clampWidth(startWidth + delta * direction / scale))
    }
    onReleased: {
      if (moved && root.pendingWidth && root.pendingWidth !== root.savedWidth) {
        root.saveSetting("labelWidth", root.pendingWidth)
        clearPreview.restart()
      } else {
        root.pendingWidth = 0
      }
    }
    onCanceled: root.pendingWidth = 0
    onWheel: wheel => root.changeVolume(wheel.angleDelta.y)

    Rectangle {
      anchors.centerIn: parent
      width: Style.space(2)
      height: Style.space(resizeEdge.containsMouse || resizeEdge.pressed ? 14 : 9)
      radius: width / 2
      color: resizeEdge.containsMouse || resizeEdge.pressed ? root.meterColor : Palette.alpha(control.foreground, 0.4)
    }
  }

  function openMusic() {
    var command = ["omarchy-shell", "dazed-16.t3-loupe-clawdius"]
    if (screen && screen.name) command.push("keyboardOnScreen", "music", screen.name)
    else command.push("keyboard", "music")
    Util.execArgv(command)
  }

  Ui.WidgetButton {
    id: control
    objectName: "clawdMusicControl"
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    horizontalMargin: 6
    fixedWidth: root.vertical ? -1
      : ticker.markerSize + (root.showLabel ? ticker.spacing + root.labelWidth + meter.width + root.edgeWidth + Style.space(6) : 0)
        + scaledHorizontalMargin * 2
    fixedHeight: root.vertical ? Style.bar.iconSlot : -1
    tooltipText: root.vertical ? qsTr("Open Music. Scroll for player volume.")
      : root.collapsed ? qsTr("Right-click to expand. Scroll for player volume.")
      : qsTr("Drag the grip to resize. Scroll for player volume. Right-click to collapse.")
    Accessible.role: Accessible.Button
    Accessible.name: root.title ? qsTr("Open Music — %1").arg(ticker.fullTitle) : qsTr("Open Music")
    Accessible.onPressAction: root.openMusic()
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.openMusic()
      else if (mouseButton === Qt.RightButton && !root.vertical) root.saveSetting("collapsed", !root.collapsed)
    }
    onWheelMoved: delta => root.changeVolume(delta)

    Loupe.MusicTicker {
      id: ticker
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: root.showLabel ? parent.left : undefined
      anchors.leftMargin: control.scaledHorizontalMargin + (root.resizeFromLeft ? root.edgeWidth : 0)
      anchors.horizontalCenter: root.showLabel ? undefined : parent.horizontalCenter
      markerSize: Math.max(1, Math.min(Style.space(27), control.barSize - Style.space(2)))
      labelLimit: root.labelWidth
      title: root.title
      artist: root.artist
      ink: control.foreground
      animate: root.playing && !Style.reduceMotion
      Accessible.ignored: true
    }

    Row {
      id: meter
      objectName: "clawdMusicSpectrum"
      visible: root.showLabel
      anchors.right: parent.right
      anchors.rightMargin: control.scaledHorizontalMargin + (root.resizeFromLeft ? 0 : root.edgeWidth)
      anchors.verticalCenter: parent.verticalCenter
      height: Math.min(Style.space(16), control.barSize - Style.space(6))
      spacing: Style.space(2)
      Accessible.ignored: true

      Repeater {
        model: 5
        Rectangle {
          required property int index
          readonly property real level: root.spectrum ? (root.spectrum.levels[index] || 0) : 0
          width: Style.space(2)
          height: Math.round(Style.space(2) + level * Math.max(0, meter.height - Style.space(2)))
          anchors.bottom: parent.bottom
          radius: width / 2
          color: root.meterColor
          opacity: 0.45 + 0.55 * level
        }
      }
    }
  }
}

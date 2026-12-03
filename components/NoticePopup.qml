import QtQuick
import Quickshell
import qs.Commons
import "../lib/IslandPlacement.js" as Placement

PopupWindow {
  id: root
  // The pill stays passive. Keyboard focus is only used once the window receives it.
  required property Item anchorItem
  required property QtObject bar
  property bool open: false
  property bool reduceMotion: false
  property alias service: pill.service
  property alias colors: pill.colors
  property alias palette: pill.palette
  property alias animationPack: pill.animationPack
  property var notice: null
  property var lastNotice: null
  readonly property bool containsMouse: open && pill.hovered
  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
  readonly property string barPosition: bar ? bar.position : "top"
  readonly property bool vertical: barPosition === "left" || barPosition === "right"
  readonly property int barThickness: {
    if (!bar) return 0
    var screen = anchorWindow ? anchorWindow.screen : null
    return screen && typeof bar.barSizeFor === "function" ? bar.barSizeFor(screen.name) : bar.barSize
  }

  signal activated()
  signal dismissed()

  onNoticeChanged: if (notice) lastNotice = notice
  color: "transparent"
  visible: progress > 0
  readonly property real preferredWidth: Style.space(pill.hasActions ? 480 : 400)
  implicitWidth: Math.min(preferredWidth, anchorWindow
    ? Math.max(1, anchorWindow.width - (vertical ? barThickness : 0) - Style.space(20)) : preferredWidth)
  implicitHeight: pill.implicitHeight

  property real progress: open ? 1 : 0
  Behavior on progress {
    NumberAnimation {
      duration: root.reduceMotion || Style.reduceMotion ? 0 : Style.duration(root.open ? 160 : 120)
      easing.type: Easing.OutCubic
    }
  }

  mask: Region {
    item: pill.surface
    radius: pill.surface.radius
  }

  anchor {
    id: placement
    window: root.anchorWindow
    edges: Edges.Top | Edges.Left
    gravity: Edges.Bottom | Edges.Right
    adjustment: PopupAdjustment.Slide
    rect.width: 1
    rect.height: 1
    onAnchoring: {
      if (!root.anchorWindow || !root.bar) return
      var w = root.anchorWindow
      var rect = Placement.noticeRect(root.barPosition, w.width, w.height,
        root.implicitWidth, root.implicitHeight, root.barThickness, pill.shadowMargin)
      placement.rect.x = rect.x
      placement.rect.y = rect.y
    }
  }

  NoticePill {
    id: pill
    anchors.fill: parent
    opacity: root.progress
    enabled: root.open
    notice: root.lastNotice
    onActivated: root.activated()
    onDismissed: root.dismissed()
  }
}

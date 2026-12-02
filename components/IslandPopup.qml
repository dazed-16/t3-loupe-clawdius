import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons

// The window keeps its maximum bounds. Only the visible island and its
// input region change, so Wayland never stretches an outdated frame.
PopupWindow {
  id: root

  required property Item anchorItem
  required property QtObject bar
  required property QtObject owner
  property bool open: false
  property bool pinned: false
  property bool reduceMotion: false
  property color highlight: tint
  property color rim: "transparent"
  property color tint: "#101315"
  property real frostAlpha: 1
  property int islandWidth: Style.space(948)
  property int islandHeight: Style.space(220)
  property int padding: Style.spacing.popupPadding
  property int edgePadding: Style.space(4)

  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
  readonly property bool vertical: !!bar && (bar.position === "left" || bar.position === "right")
  readonly property bool fromBottom: !!bar && bar.position === "bottom"
  readonly property int edgeGap: vertical ? Style.gapsOut : 0
  readonly property int barThickness: bar ? Math.max(0, Number(bar.barSize) || 0) : 0
  readonly property int widthLimit: anchorWindow ? Math.max(1,
    anchorWindow.width - (vertical ? barThickness + edgeGap : 0) - Style.space(16)) : Style.space(948)
  readonly property int heightLimit: anchorWindow ? Math.max(1,
    anchorWindow.height - (vertical ? 0 : barThickness) - Style.space(12)) : Style.space(560)
  readonly property int cardWidth: Math.min(islandWidth, widthLimit)
  readonly property int cardHeight: Math.min(islandHeight, heightLimit)
  readonly property bool containsMouse: surfaceHover.hovered
  property real progress: open ? 1 : 0
  Behavior on progress {
    id: opening
    NumberAnimation {
      duration: root.reduceMotion ? 0 : Style.duration(opening.targetValue > 0 ? 280 : 170)
    }
  }

  function ease(t) { return 1 - Math.pow(1 - Math.max(0, Math.min(1, t)), 3) }
  readonly property real widthProgress: ease(progress / 0.65)
  readonly property real heightProgress: ease((progress - 0.07) / 0.93)
  readonly property real contentProgress: ease((progress - 0.30) / 0.70)

  default property alias contentItem: holder.children

  color: "transparent"
  visible: open || progress > 0
  implicitWidth: Math.min(Style.space(948), widthLimit)
  implicitHeight: Math.min(Style.space(640), heightLimit)
  mask: Region { item: root.open ? surface : null }

  onOpenChanged: {
    if (!bar) return
    if (open) bar.requestPopout(owner)
    else if (bar.activePopout === owner) bar.releasePopout(owner)
  }

  HyprlandFocusGrab {
    active: root.open && root.pinned
    windows: root.anchorWindow ? [root, root.anchorWindow] : [root]
    onCleared: if (root.open && root.pinned) root.owner.close()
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
      var mark = w.contentItem.mapFromItem(root.anchorItem, 0, 0)
      var x = (w.width - root.implicitWidth) / 2
      var y = root.fromBottom ? mark.y - root.implicitHeight : mark.y + root.anchorItem.height
      if (root.vertical) {
        x = root.bar.position === "left" ? mark.x + root.anchorItem.width + root.edgeGap
          : mark.x - root.implicitWidth - root.edgeGap
        y = Math.max(0, Math.min(w.height - root.implicitHeight,
          mark.y + (root.anchorItem.height - root.implicitHeight) / 2))
      }
      placement.rect.x = Math.round(x)
      placement.rect.y = Math.round(y)
    }
  }

  Rectangle {
    id: surface
    readonly property real startWidth: Math.min(root.cardWidth, Style.space(200))
    width: Math.round(startWidth + (root.cardWidth - startWidth) * root.widthProgress)
    height: Math.round(Style.space(5) + (root.cardHeight - Style.space(5)) * root.heightProgress)
    x: Math.round((parent.width - width) / 2)
    y: root.fromBottom ? parent.height - height : 0
    radius: Math.min(Style.space(30), height / 2)
    topLeftRadius: root.vertical || root.fromBottom ? radius : 0
    topRightRadius: topLeftRadius
    bottomLeftRadius: root.vertical || !root.fromBottom ? radius : 0
    bottomRightRadius: bottomLeftRadius
    border.width: 1
    border.color: root.rim
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.rgba(root.highlight.r, root.highlight.g, root.highlight.b, root.frostAlpha) }
      GradientStop { position: 1; color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, root.frostAlpha) }
    }
    opacity: Math.min(1, root.progress * 5)
    clip: true

    Behavior on height {
      enabled: root.open && root.progress >= 1 && !root.reduceMotion
      NumberAnimation { duration: Style.duration(210); easing.type: Easing.OutCubic }
    }

    Item {
      id: holder
      LayoutMirroring.enabled: I18n.rightToLeft
      LayoutMirroring.childrenInherit: true
      width: root.cardWidth - root.padding * 2
      height: root.cardHeight - root.padding - root.edgePadding
      x: (surface.width - width) / 2
      y: root.fromBottom ? surface.height - root.cardHeight + root.padding : root.edgePadding
      opacity: root.contentProgress
    }

    HoverHandler { id: surfaceHover }
  }
}

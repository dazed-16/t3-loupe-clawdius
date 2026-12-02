import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import "../lib/IslandPlacement.js" as Placement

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
  property color rim: "transparent"
  property color highlight: "transparent"
  property color tint: "#101315"
  property color darkFalloff: tint
  property int islandWidth: Style.space(948)
  property int islandHeight: Style.space(220)
  property int padding: Style.spacing.popupPadding
  property int edgePadding: Style.space(4)

  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
  readonly property string barPosition: bar ? bar.position : "top"
  readonly property bool vertical: barPosition === "left" || barPosition === "right"
  readonly property bool fromBottom: barPosition === "bottom"
  readonly property int edgeGap: 0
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
  visible: progress > 0
  implicitWidth: Math.min(Style.space(948), widthLimit)
  implicitHeight: Math.min(Style.space(640), heightLimit)
  mask: Region {
    item: Placement.maskItem(root.visible, surface)
    topLeftRadius: root.fromBottom || root.barPosition === "right" ? Style.space(22)
      : root.barPosition === "top" ? 0 : Style.space(12)
    topRightRadius: root.fromBottom || root.barPosition === "left" ? Style.space(22)
      : root.barPosition === "top" ? 0 : Style.space(12)
    bottomLeftRadius: !root.fromBottom && (root.barPosition === "top" || root.barPosition === "right") ? Style.space(22)
      : root.barPosition === "bottom" ? 0 : Style.space(12)
    bottomRightRadius: !root.fromBottom && (root.barPosition === "top" || root.barPosition === "left") ? Style.space(22)
      : root.barPosition === "bottom" ? 0 : Style.space(12)
  }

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
      var rect = Placement.popupRect(root.barPosition, w.width, w.height,
        root.implicitWidth, root.implicitHeight, root.barThickness, root.edgeGap)
      placement.rect.x = rect.x
      placement.rect.y = rect.y
    }
  }

  Item {
    id: surface
    readonly property real startWidth: Math.min(root.cardWidth, Style.space(200))
    width: Math.round(startWidth + (root.cardWidth - startWidth) * root.widthProgress)
    height: Math.round(Style.space(5) + (root.cardHeight - Style.space(5)) * root.heightProgress)
    x: Math.round((parent.width - width) / 2)
    y: root.fromBottom ? parent.height - height : 0
    opacity: Math.min(1, root.progress * 5)

    IslandSurface {
      anchors.fill: parent
      edge: root.barPosition === "bottom" ? "bottom"
        : root.barPosition === "left" ? "left"
        : root.barPosition === "right" ? "right" : "top"
      barBackground: root.bar ? root.bar.background : root.tint
      tint: root.tint
      rim: root.rim
      highlight: root.highlight
      darkFalloff: root.darkFalloff
      alpha: 1
      shoulderRadius: Style.space(12)
      cornerRadius: Style.space(22)
    }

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

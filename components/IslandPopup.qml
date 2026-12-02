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

  default property alias islandContent: holder.children

  color: "transparent"
  visible: progress > 0
  implicitWidth: Math.min(Style.space(948), widthLimit)
  implicitHeight: Math.min(Style.space(640), heightLimit)
  // The two shoulder cutouts match the circular arcs in IslandSurface.
  mask: Region {
    readonly property int shoulder: skin.shoulder
    readonly property int corner: skin.corner
    x: surface.x + (root.vertical ? 0 : shoulder)
    y: surface.y + (root.vertical ? shoulder : 0)
    width: surface.width - (root.vertical ? 0 : 2 * shoulder)
    height: surface.height - (root.vertical ? 2 * shoulder : 0)
    topLeftRadius: root.fromBottom || root.barPosition === "right" ? corner : 0
    topRightRadius: root.fromBottom || root.barPosition === "left" ? corner : 0
    bottomLeftRadius: root.barPosition === "top" || root.barPosition === "right" ? corner : 0
    bottomRightRadius: root.barPosition === "top" || root.barPosition === "left" ? corner : 0

    Region {
      id: leadingShoulder
      x: surface.x + (root.barPosition === "right" ? surface.width - skin.shoulder : 0)
      y: surface.y + (root.fromBottom ? surface.height - skin.shoulder : 0)
      width: skin.shoulder
      height: skin.shoulder

      Region {
        intersection: Intersection.Subtract
        x: leadingShoulder.x; y: leadingShoulder.y
        width: skin.shoulder; height: skin.shoulder
        topLeftRadius: root.barPosition === "left" ? skin.shoulder : 0
        topRightRadius: root.barPosition === "top" || root.barPosition === "right" ? skin.shoulder : 0
        bottomRightRadius: root.fromBottom ? skin.shoulder : 0
      }
    }

    Region {
      id: trailingShoulder
      x: surface.x + (root.barPosition === "left" ? 0 : surface.width - skin.shoulder)
      y: surface.y + (root.barPosition === "top" ? 0 : surface.height - skin.shoulder)
      width: skin.shoulder
      height: skin.shoulder

      Region {
        intersection: Intersection.Subtract
        x: trailingShoulder.x; y: trailingShoulder.y
        width: skin.shoulder; height: skin.shoulder
        topLeftRadius: root.barPosition === "top" ? skin.shoulder : 0
        bottomLeftRadius: root.fromBottom || root.barPosition === "left" ? skin.shoulder : 0
        bottomRightRadius: root.barPosition === "right" ? skin.shoulder : 0
      }
    }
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
      id: skin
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

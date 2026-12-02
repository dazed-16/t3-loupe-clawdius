import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Commons

// Experimental presentation: the panel as a centered floating card over a dimmed
// backdrop, sized for many threads. Click outside or press Esc to close.
PanelWindow {
  id: win

  property bool open: false
  property var bar: null
  property var owner: null
  required property QtObject palette
  // Wider as the text grows, so a size bump adds legibility rather than truncation.
  property real cardWidth: Style.space(820 + Math.max(0, Typo.bump) * 56)
  property real maxHeightRatio: 0.84
  property bool reduceMotion: false
  default property alias contentData: slot.data
  readonly property alias card: card
  readonly property real padding: Style.spacing.popupPadding + Style.space(6)

  signal dismissRequested()

  readonly property bool shown: open
  visible: open || card.opacity > 0.01
  color: "transparent"
  anchors { top: true; bottom: true; left: true; right: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "t3-loupe"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  // Only one bar popup at a time: take the shared slot while open.
  onOpenChanged: {
    if (!bar || !owner) return
    if (open && typeof bar.requestPopout === "function") bar.requestPopout(owner)
    if (!open && typeof bar.releasePopout === "function") bar.releasePopout(owner)
  }

  // Backdrop
  Rectangle {
    anchors.fill: parent
    color: "#000000"
    // Strong enough to read on dark themes, where a light dim barely registers.
    opacity: win.open ? 0.40 : 0
    Behavior on opacity { NumberAnimation { duration: win.reduceMotion ? 0 : Style.duration(180); easing.type: Easing.OutCubic } }
    MouseArea {
      anchors.fill: parent
      onClicked: win.dismissRequested()
    }
  }

  RectangularShadow {
    anchors.fill: card
    radius: card.radius
    blur: Style.space(30)
    spread: Style.space(2)
    offset: Qt.vector2d(0, Style.space(10))
    color: "#66000000"
    opacity: card.opacity
  }

  Rectangle {
    id: card
    // As tall as its content, up to a share of the screen. Its top is where the top of the
    // tallest card would be, whatever its own height, so when the content grows or shrinks (a
    // longer detail, another view) the rows stay where they are and only the card's foot moves.
    readonly property real tallest: win.height * (win.maxHeightRatio + Math.max(0, Typo.bump) * 0.02)
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round((win.height - tallest) / 2)
    width: Math.min(win.cardWidth, win.width - Style.gapsOut * 4)
    height: Math.min(tallest, slot.implicitContentHeight + win.padding * 2)
    // The foot glides to its new place; with reduced motion it is simply there.
    Behavior on height { enabled: win.open && !win.reduceMotion; NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
    radius: Style.space(23)
    gradient: Gradient {
      GradientStop { position: 0; color: win.palette.alpha(win.palette.surfaceTop, 0.97) }
      GradientStop { position: 1; color: win.palette.alpha(win.palette.surfaceBottom, 0.99) }
    }
    // A quiet hairline; the dimmed backdrop already separates the card.
    border.width: 1
    border.color: win.palette.rim
    opacity: win.open ? 1 : 0
    scale: win.open ? 1 : 0.965
    Behavior on opacity { NumberAnimation { duration: win.reduceMotion ? 0 : Style.duration(180); easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: win.reduceMotion ? 0 : Style.duration(220); easing.type: Easing.OutCubic } }

    Rectangle {
      anchors.fill: parent
      anchors.margins: 2
      radius: Math.max(0, card.radius - 2)
      color: "transparent"
      border.width: 1
      border.color: win.palette.shine
      opacity: 0.38
    }

    // Swallow clicks so they don't reach the backdrop.
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

    Item {
      id: slot
      anchors.fill: parent
      anchors.margins: win.padding
      readonly property real implicitContentHeight: children.length ? children[0].implicitHeight : 0
    }
  }
}

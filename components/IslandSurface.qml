import QtQuick

// The floating island's frosted card. A plain Rectangle, so resizing it
// every frame while the island opens costs nothing to re-tessellate.
Rectangle {
  id: root

  property string edge: "top" // the bar edge it hangs from; the falloff runs away from it
  property color tint: "#101315"
  property color rim: "transparent"
  property color highlight: "transparent"
  property color darkFalloff: tint
  property real cornerRadius: 22

  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property bool reversed: edge === "bottom" || edge === "right"

  radius: Math.min(cornerRadius, width / 2, height / 2)
  border.width: highlight.a > 0 ? 1 : 0
  border.color: highlight
  gradient: Gradient {
    orientation: root.vertical ? Gradient.Horizontal : Gradient.Vertical
    GradientStop { position: root.reversed ? 1 : 0; color: root.tint }
    GradientStop { position: 0.58; color: root.tint }
    GradientStop { position: root.reversed ? 0 : 1; color: root.darkFalloff }
  }

  // Faint inner sheen, the glass's top edge.
  Rectangle {
    anchors.fill: parent
    anchors.margins: 1
    radius: Math.max(0, root.radius - 1)
    color: "transparent"
    border.width: root.rim.a > 0 ? 1 : 0
    border.color: root.rim
    opacity: 0.42
  }
}

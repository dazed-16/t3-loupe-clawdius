import QtQuick
import QtQuick.Effects
import qs.Commons

// Raises its parent card off the frosted island. Sits under the parent (z -1),
// so the card itself must be opaque.
Item {
  id: root
  required property QtObject palette
  property real radius: 0
  property real depth: 1

  anchors.fill: parent
  z: -1

  RectangularShadow {
    anchors.fill: parent
    radius: root.radius
    offset: Qt.vector2d(-Style.space(3) * root.depth, -Style.space(3) * root.depth)
    blur: Style.space(8) * root.depth
    color: root.palette ? root.palette.liftLight : "transparent"
  }
  RectangularShadow {
    anchors.fill: parent
    radius: root.radius
    offset: Qt.vector2d(Style.space(4) * root.depth, Style.space(5) * root.depth)
    blur: Style.space(14) * root.depth
    color: root.palette ? root.palette.liftDark : "transparent"
  }
}

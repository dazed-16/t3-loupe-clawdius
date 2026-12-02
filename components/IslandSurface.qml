import QtQuick
import QtQuick.Shapes

Item {
  id: root

  property string edge: "top" // the bar edge this surface grows from
  property color barBackground: "#101315"
  property color tint: "#101315"
  property color rim: "transparent"
  property color highlight: "transparent"
  property color darkFalloff: tint
  property real alpha: 1
  property real shoulderRadius: 12
  property real cornerRadius: 22

  readonly property bool vertical: edge === "left" || edge === "right"
  readonly property int shoulder: Math.floor(Math.min(shoulderRadius, width / 3, height / 3))
  readonly property int corner: Math.floor(Math.max(0, Math.min(cornerRadius,
    width / 2 - (vertical ? 0 : shoulder), height / 2 - (vertical ? shoulder : 0), (vertical ? width : height) - shoulder)))

  function outline() {
    var w = width, h = height, s = shoulder, r = corner
    if (edge === "bottom")
      return `M 0 ${h} A ${s} ${s} 0 0 0 ${s} ${h-s} L ${s} ${r} A ${r} ${r} 0 0 1 ${s+r} 0 L ${w-s-r} 0 A ${r} ${r} 0 0 1 ${w-s} ${r} L ${w-s} ${h-s} A ${s} ${s} 0 0 0 ${w} ${h} Z`;
    if (edge === "left")
      return `M 0 0 A ${s} ${s} 0 0 0 ${s} ${s} L ${w-r} ${s} A ${r} ${r} 0 0 1 ${w} ${s+r} L ${w} ${h-s-r} A ${r} ${r} 0 0 1 ${w-r} ${h-s} L ${s} ${h-s} A ${s} ${s} 0 0 0 0 ${h} Z`;
    if (edge === "right")
      return `M ${w} ${h} A ${s} ${s} 0 0 0 ${w-s} ${h-s} L ${r} ${h-s} A ${r} ${r} 0 0 1 0 ${h-s-r} L 0 ${s+r} A ${r} ${r} 0 0 1 ${r} ${s} L ${w-s} ${s} A ${s} ${s} 0 0 0 ${w} 0 Z`;
    return `M 0 0 L ${w} 0 A ${s} ${s} 0 0 0 ${w-s} ${s} L ${w-s} ${h-r} A ${r} ${r} 0 0 1 ${w-s-r} ${h} L ${s+r} ${h} A ${r} ${r} 0 0 1 ${s} ${h-r} L ${s} ${s} A ${s} ${s} 0 0 0 0 0 Z`;
  }

  function rimPath() {
    var w = width, h = height, s = shoulder, r = corner
    if (edge === "bottom") return `M ${s} ${h-s} L ${s} ${r} A ${r} ${r} 0 0 1 ${s+r} 0 L ${w-s-r} 0 A ${r} ${r} 0 0 1 ${w-s} ${r} L ${w-s} ${h-s}`;
    if (edge === "left") return `M ${s} ${s} L ${w-r} ${s} A ${r} ${r} 0 0 1 ${w} ${s+r} L ${w} ${h-s-r} A ${r} ${r} 0 0 1 ${w-r} ${h-s} L ${s} ${h-s}`;
    if (edge === "right") return `M ${w-s} ${h-s} L ${r} ${h-s} A ${r} ${r} 0 0 1 0 ${h-s-r} L 0 ${s+r} A ${r} ${r} 0 0 1 ${r} ${s} L ${w-s} ${s}`;
    return `M ${w-s} ${s} L ${w-s} ${h-r} A ${r} ${r} 0 0 1 ${w-s-r} ${h} L ${s+r} ${h} A ${r} ${r} 0 0 1 ${s} ${h-r} L ${s} ${s}`;
  }

  Shape {
    anchors.fill: parent
    ShapePath {
      fillRule: ShapePath.WindingFill
      strokeColor: "transparent"
      fillGradient: LinearGradient {
          x1: root.edge === "left" ? 0 : root.edge === "right" ? root.width : 0
          y1: root.edge === "bottom" ? root.height : 0
          x2: root.edge === "left" ? root.width : root.edge === "right" ? 0 : root.width
          y2: root.edge === "bottom" ? 0 : root.height
          GradientStop { position: 0; color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, root.tint.a * root.alpha) }
          GradientStop { position: 0.58; color: Qt.rgba(root.tint.r, root.tint.g, root.tint.b, root.tint.a * root.alpha) }
          GradientStop { position: 1; color: Qt.rgba(root.darkFalloff.r, root.darkFalloff.g, root.darkFalloff.b, root.darkFalloff.a * root.alpha) }
      }
      PathSvg { path: root.outline() }
    }
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.highlight
      strokeWidth: root.rim.a > 0 ? 1 : 0
      PathSvg { path: root.rimPath() }
    }
  }

  // Static inner highlight: the same top-left relief as the Quick Chat card.
  Shape {
    anchors.fill: parent
    anchors.margins: 1
    opacity: 0.42
    ShapePath {
      fillColor: "transparent"
      strokeColor: root.rim
      strokeWidth: root.rim.a > 0 ? 1 : 0
      PathSvg { path: root.rimPath() }
    }
  }

  Rectangle {
    x: root.edge === "right" ? root.width - width : 0
    y: root.edge === "bottom" ? root.height - height : 0
    width: root.edge === "left" || root.edge === "right" ? 1 : root.width
    height: root.edge === "top" || root.edge === "bottom" ? 1 : root.height
    color: root.barBackground
    antialiasing: false
  }
}

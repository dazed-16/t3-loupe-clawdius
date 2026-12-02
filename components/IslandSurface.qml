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

  function outline() {
    var w = width, h = height, s = Math.min(shoulderRadius, w / 3, h / 3)
    var r = Math.min(cornerRadius, w / 2, h / 2)
    if (edge === "bottom")
      return `M 0 ${h-s} C 0 ${h-s/2} ${s/2} ${h} ${s} ${h} L ${w-s} ${h} C ${w-s/2} ${h} ${w} ${h-s/2} ${w} ${h-s} L ${w} ${r} Q ${w} 0 ${w-r} 0 L ${r} 0 Q 0 0 0 ${r} Z`;
    if (edge === "left")
      return `M ${s} 0 C ${s/2} 0 0 ${s/2} 0 ${s} L 0 ${h-s} C 0 ${h-s/2} ${s/2} ${h} ${s} ${h} L ${w-r} ${h} Q ${w} ${h} ${w} ${h-r} L ${w} ${r} Q ${w} 0 ${w-r} 0 Z`;
    if (edge === "right")
      return `M ${r} 0 Q 0 0 0 ${r} L 0 ${h-r} Q 0 ${h} ${r} ${h} L ${w-s} ${h} C ${w-s/2} ${h} ${w} ${h-s/2} ${w} ${h-s} L ${w} ${s} C ${w} ${s/2} ${w-s/2} 0 ${w-s} 0 Z`;
    return `M 0 0 L ${w} 0 C ${w-s/3} 0 ${w-s} ${s/3} ${w-s} ${s} L ${w-s} ${h-r} Q ${w-s} ${h} ${w-s-r} ${h} L ${s+r} ${h} Q ${s} ${h} ${s} ${h-r} L ${s} ${s} C ${s} ${s/3} ${s/3} 0 0 0 Z`;
  }

  function rimPath() {
    var w = width, h = height, s = Math.min(shoulderRadius, w / 3, h / 3)
    var r = Math.min(cornerRadius, w / 2, h / 2)
    if (edge === "bottom") return `M 0 ${h-s} C 0 ${h-s/2} ${s/2} ${h} ${s} ${h} L ${w-s} ${h} C ${w-s/2} ${h} ${w} ${h-s/2} ${w} ${h-s} L ${w} ${r} Q ${w} 0 ${w-r} 0 M ${r} 0 Q 0 0 0 ${r} L 0 ${h-s}`;
    if (edge === "left") return `M ${s} 0 C ${s/2} 0 0 ${s/2} 0 ${s} L 0 ${h-s} C 0 ${h-s/2} ${s/2} ${h} ${s} ${h} L ${w-r} ${h} Q ${w} ${h} ${w} ${h-r} L ${w} ${r} Q ${w} 0 ${w-r} 0`;
    if (edge === "right") return `M ${r} 0 Q 0 0 0 ${r} L 0 ${h-r} Q 0 ${h} ${r} ${h} L ${w-s} ${h} C ${w-s/2} ${h} ${w} ${h-s/2} ${w} ${h-s} L ${w} ${s} C ${w} ${s/2} ${w-s/2} 0 ${w-s} 0`;
    return `M ${s} ${s} L ${s} ${h-r} Q ${s} ${h} ${s+r} ${h} L ${w-s-r} ${h} Q ${w-s} ${h} ${w-s} ${h-r} L ${w-s} ${s}`;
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

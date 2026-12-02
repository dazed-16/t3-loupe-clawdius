import QtQuick
import qs.Commons

Rectangle {
  id: root

  required property QtObject pal
  property string label: ""
  property string icon: ""
  property string kind: "secondary"
  property bool iconOnly: false
  property bool compact: false
  property bool dense: false
  property string fontFamily: Style.font.family
  property string accessibleName: label
  signal clicked()

  readonly property bool primary: kind === "primary"
  readonly property color ink: primary ? pal.primaryInk : pal.fg

  implicitHeight: Style.space(dense ? 24 : compact ? 28 : 32)
  implicitWidth: iconOnly ? implicitHeight : content.implicitWidth + Style.space(20)
  width: implicitWidth
  height: implicitHeight
  radius: height / 2
  color: primary ? pal.primary : kind === "quiet" && !hover.hovered
    ? "transparent" : pal.raised
  border.width: 1
  border.color: primary || hover.hovered ? pal.focus : pal.rim
  opacity: enabled ? 1 : 0.55

  Row {
    id: content
    anchors.centerIn: parent
    spacing: Style.space(6)

    LucideIcon {
      visible: root.icon !== ""
      anchors.verticalCenter: parent.verticalCenter
      name: root.icon
      size: Style.space(13)
      color: root.ink
    }

    Text {
      visible: !root.iconOnly && root.label !== ""
      anchors.verticalCenter: parent.verticalCenter
      text: root.label
      textFormat: Text.PlainText
      color: root.ink
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
      font.bold: root.primary
    }
  }

  HoverHandler { id: hover; cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
  TapHandler { onTapped: if (root.enabled) root.clicked() }
  Accessible.role: Accessible.Button
  Accessible.name: accessibleName
  Accessible.onPressAction: if (root.enabled) root.clicked()
}

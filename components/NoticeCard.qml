import QtQuick
import qs.Commons
import "../lib/Notices.js" as Notices

Rectangle {
  id: root

  property var notice: null
  property var colors: ({})
  property QtObject islandPalette: null
  property bool reduceMotion: false
  property bool integrated: false
  property string animationPack: "classic"
  readonly property bool hovered: hover.hovered

  signal activated()
  signal dismissed()

  readonly property string mood: notice ? Notices.mood(notice) : "idle"
  readonly property color tone: (mood === "waiting" ? colors.ask
    : mood === "done" ? colors.success
    : mood === "failed" ? colors.attention
    : mood === "sleep" ? colors.warning
    : colors.accent) || "#d97757"
  readonly property int inset: Style.space(10)

  implicitHeight: Math.max(clawd.height, lines.implicitHeight, closeButton.height) + inset * 2
  color: integrated ? islandPalette ? islandPalette.raised : colors.surfaceRaised || "transparent" : islandPalette ? islandPalette.raised : colors.surface || "transparent"
  radius: integrated ? 0 : islandPalette ? Style.space(18) : Style.cornerRadius
  border.width: 1
  border.color: islandPalette ? islandPalette.rim : colors.rim || "transparent"

  IslandCrab {
    id: clawd
    anchors.left: parent.left
    anchors.leftMargin: root.inset
    anchors.verticalCenter: parent.verticalCenter
    unit: Math.max(1, Math.round(Style.space(2)))
    pal: root.islandPalette
    color: root.islandPalette ? (root.mood === "sleep" || root.mood === "failed" ? root.islandPalette.idleCrab : root.islandPalette.crab) : root.tone
    mood: root.mood
    animationPack: root.animationPack
    badge: root.mood === "sleep" ? "limited" : root.mood === "idle" ? "" : root.mood
    ring: root.color
    animate: visible && root.notice !== null && !root.reduceMotion && !Style.reduceMotion
  }

  Column {
    id: lines
    anchors.left: clawd.right
    anchors.leftMargin: root.inset
    anchors.right: closeButton.left
    anchors.rightMargin: root.inset
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(2)

    Text {
      id: heading
      width: parent.width
      text: root.notice ? root.notice.title : ""
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: root.islandPalette ? root.islandPalette.strong : root.colors.text || "white"
      font.family: Style.font.family
      font.pixelSize: Typo.body
      font.bold: true
    }

    Text {
      width: parent.width
      visible: text.length > 0
      text: root.notice ? root.notice.body : ""
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: root.islandPalette ? root.islandPalette.muted : root.colors.textDim || "lightgray"
      font.family: Style.font.family
      font.pixelSize: Typo.bodySmall
    }
  }

  HoverHandler { id: hover }

  MouseArea {
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    onClicked: root.activated()
    Accessible.role: Accessible.Button
    Accessible.name: heading.text
    Accessible.onPressAction: root.activated()
  }

  MouseArea {
    id: closeButton
    width: Style.space(28)
    height: width
    anchors.right: parent.right
    anchors.rightMargin: root.inset
    anchors.verticalCenter: parent.verticalCenter
    cursorShape: Qt.PointingHandCursor
    hoverEnabled: true
    onClicked: root.dismissed()
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Dismiss notification")
    Accessible.onPressAction: root.dismissed()

    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius
      color: closeButton.containsMouse ? root.colors.surfaceRaised || "transparent" : "transparent"
    }
    LucideIcon {
      anchors.centerIn: parent
      name: "x"
      color: root.colors.text || "white"
      size: Style.space(14)
    }
  }
}

import QtQuick
import qs.Commons
import "../lib/Notices.js" as Notices

Rectangle {
  id: root

  property var notice: null
  property var colors: ({})
  property QtObject islandPalette: null
  property bool reduceMotion: false
  property bool pill: false
  property bool keyboardEnabled: pill
  readonly property bool keyboardFocused: openButton.activeFocus || closeButton.activeFocus
  function focusAction() { openButton.forceActiveFocus(Qt.TabFocusReason) }
  property var service: null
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
  readonly property int inset: Style.space(pill ? 16 : 10)

  implicitHeight: Math.max(clawd.height, lines.implicitHeight, closeButton.height) + Style.space(10) * 2
  color: islandPalette ? islandPalette.raised : colors.surface || "transparent"
  radius: pill ? height / 2 : islandPalette ? Style.space(18) : Style.cornerRadius
  border.width: 1
  border.color: openButton.activeFocus && keyboardEnabled && islandPalette ? islandPalette.strong
    : islandPalette ? islandPalette.rim : colors.rim || "transparent"

  IslandCrab {
    id: clawd
    anchors.left: parent.left
    anchors.leftMargin: root.inset
    anchors.verticalCenter: parent.verticalCenter
    unit: Math.max(1, Math.round(Style.space(2)))
    pal: root.islandPalette
    atlas: root.service && root.service.noticePet ? root.service.noticePet(root.notice) : ""
    color: root.islandPalette ? (root.mood === "sleep" || root.mood === "failed" ? root.islandPalette.idleCrab : root.islandPalette.crab) : root.tone
    mood: root.mood
    animationPack: root.animationPack
    badge: root.pill ? "" : root.mood === "sleep" ? "limited" : root.mood === "idle" ? "" : root.mood
    ring: root.color
    animate: !root.pill && visible && root.notice !== null && !root.reduceMotion && !Style.reduceMotion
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

  Rectangle {
    visible: root.pill && !!root.islandPalette && root.notice && root.notice.severity === "attention"
    anchors.left: clawd.left
    anchors.bottom: clawd.bottom
    width: Style.space(7)
    height: width
    radius: width / 2
    color: root.islandPalette ? root.islandPalette.primary : "transparent"
  }

  HoverHandler { id: hover }

  MouseArea {
    id: openButton
    anchors.fill: parent
    cursorShape: Qt.PointingHandCursor
    activeFocusOnTab: root.keyboardEnabled
    KeyNavigation.tab: closeButton
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) root.activated() }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) root.activated() }
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) root.activated() }
    Keys.onEscapePressed: event => { if (root.keyboardEnabled) root.dismissed(); else event.accepted = false }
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
    activeFocusOnTab: root.keyboardEnabled
    Keys.onReturnPressed: root.dismissed()
    Keys.onEnterPressed: root.dismissed()
    Keys.onSpacePressed: root.dismissed()
    Keys.onEscapePressed: event => { if (root.keyboardEnabled) root.dismissed(); else event.accepted = false }
    onClicked: root.dismissed()
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Dismiss notification")
    Accessible.onPressAction: root.dismissed()

    Rectangle {
      anchors.fill: parent
      radius: root.pill ? height / 2 : Style.cornerRadius
      color: closeButton.containsMouse || closeButton.activeFocus ? (root.islandPalette ? root.islandPalette.well : root.colors.surfaceRaised || "transparent") : "transparent"
    }
    LucideIcon {
      anchors.centerIn: parent
      name: "x"
      color: root.colors.text || "white"
      size: Style.space(14)
    }
  }
}

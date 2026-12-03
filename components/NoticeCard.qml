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

  // A command notice carries the command and its decision, so it can be answered without opening Clawd Watch.
  readonly property bool commandNotice: pill && !!service && !!notice && notice.kind === "needs_input" && notice.pendingKind === "command"
  readonly property var row: commandNotice && notice.key ? service.rowByKey(notice.key) : null
  readonly property string rowKey: row ? row.key : ""
  readonly property var detail: row && service.details ? service.details[row.key] || null : null
  readonly property var request: {
    var pending = detail && detail.pending ? detail.pending.filter(function(r) { return r.kind === "command" }) : []
    return pending[0] || null
  }
  readonly property var approvals: approvalsLoader.item
  readonly property bool hasActions: request !== null && !!approvals && approvals.canRespond
  onRowKeyChanged: if (row) service.requestDetail(row.envId, row.id)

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
  radius: pill ? (hasActions ? Style.space(22) : height / 2) : islandPalette ? Style.space(18) : Style.cornerRadius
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
    // Above the card's own click area, so the decision buttons get their clicks.
    z: 1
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
      visible: text.length > 0 && !root.hasActions
      text: root.notice ? root.notice.body : ""
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: root.islandPalette ? root.islandPalette.muted : root.colors.textDim || "lightgray"
      font.family: Style.font.family
      font.pixelSize: Typo.bodySmall
    }

    Text {
      id: commandLine
      objectName: "noticeCommand"
      width: parent.width
      visible: root.hasActions
      text: root.approvals && (root.approvals.busy || root.approvals.responseState === "error") ? root.approvals.responseText
        : root.request ? root.request.prompt : ""
      textFormat: Text.PlainText
      wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      maximumLineCount: 3
      elide: Text.ElideRight
      color: root.islandPalette ? root.islandPalette.strong : root.colors.text || "white"
      font.family: Style.font.resolvedFamily || "monospace"
      font.pixelSize: Typo.bodySmall
    }

    Loader {
      id: approvalsLoader
      width: parent.width
      height: item ? item.implicitHeight : 0
      visible: root.hasActions
      active: root.commandNotice
      sourceComponent: CommandApprovalActions {
      topPadding: Style.space(4)
      service: root.service
      row: root.row
      request: root.request
      compact: true
      keyHints: false
      // Approve only a command shown in full; a cut-off one opens the full text instead.
      allowAccept: !!root.request && commandLine.text === root.request.prompt && !commandLine.truncated
      foreground: root.islandPalette ? root.islandPalette.strong : root.colors.text || "white"
      accent: root.islandPalette ? root.islandPalette.focus : root.colors.accent || "white"
      muted: root.islandPalette ? root.islandPalette.muted : root.colors.textDim || "lightgray"
      fontFamily: Style.font.family
      onReviewRequested: root.activated()
      }
    }
  }

  // Once the decision is confirmed the notice has done its job.
  Timer {
    running: root.hasActions && root.approvals.responseState === "sent"
    interval: 1200
    onTriggered: root.dismissed()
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

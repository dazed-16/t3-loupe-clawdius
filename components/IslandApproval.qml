import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.Commons
import qs.Ui
import "../lib/IslandModel.js" as Island

Rectangle {
  id: root

  required property QtObject palette
  property var service: null
  property bool active: false
  property bool showWhenEmpty: false
  property string preferredKey: ""
  property real commandHeight: Style.space(144)
  property string selectedKey: ""
  property int requestIndex: 0
  property bool expanded: false
  property var actions: null
  signal openInT3(var row)

  readonly property var candidates: service ? Island.commandApprovalRows(service.rows) : []
  readonly property int threadIndex: candidates.findIndex(function(row) { return row.key === selectedKey })
  readonly property var thread: candidates[selectedKey ? threadIndex : 0] || null
  readonly property string threadKey: thread ? thread.key : ""
  readonly property var detail: thread && service ? service.details[thread.key] || null : null
  readonly property var requests: detail ? detail.pending.filter(function(request) { return request.kind === "command" }) : []
  readonly property int selectedRequestIndex: Math.max(0, Math.min(requestIndex, requests.length - 1))
  readonly property var request: requests[selectedRequestIndex] || null
  readonly property string requestKey: request ? JSON.stringify([threadKey, request.id, request.prompt]) : ""
  readonly property bool canGoBack: threadIndex > 0 || selectedRequestIndex > 0
  readonly property bool canGoNext: thread === null ? candidates.length > 0
    : Math.max(0, threadIndex) < candidates.length - 1 || selectedRequestIndex < requests.length - 1
  readonly property string singleLine: request ? request.prompt.replace(/\n/g, " ") : ""
  readonly property bool needsExpansion: request !== null && (request.prompt.indexOf("\n") >= 0
    || summary.width <= 0 || commandMetrics.advanceWidth > summary.width)
  property bool waited: false

  visible: active && (thread !== null || selectedKey !== "" || showWhenEmpty)
  implicitHeight: body.implicitHeight + Style.space(24)
  radius: Style.space(18)
  gradient: Gradient {
    GradientStop { position: 0; color: root.palette.raised }
    GradientStop { position: 1; color: root.palette.card }
  }

  SoftLift { palette: root.palette; radius: root.radius }

  function selectPreferred() {
    if (preferredKey) selectedKey = preferredKey
    else if (active && !selectedKey && thread) selectedKey = thread.key
  }
  function handleKey(key) {
    if (!visible) return false
    if (key === Qt.Key_Y || key === Qt.Key_N) {
      if (actions) actions.submit(key === Qt.Key_Y ? "accept" : "decline")
      return true
    }
    if (key === Qt.Key_Space && needsExpansion) {
      expanded = !expanded
      return true
    }
    if (key === Qt.Key_Escape && expanded) {
      expanded = false
      return true
    }
    if (expanded && (key === Qt.Key_Up || key === Qt.Key_Down)) {
      var scroll = commandScroll.contentItem
      var delta = key === Qt.Key_Down ? Style.space(36) : -Style.space(36)
      scroll.contentY = Math.max(0, Math.min(scroll.contentHeight - scroll.height, scroll.contentY + delta))
      return true
    }
    return false
  }
  function selectRelative(direction) {
    if (!thread && candidates.length) {
      selectedKey = candidates[0].key
      return
    }
    var index = selectedRequestIndex + direction
    if (index >= 0 && index < requests.length) {
      requestIndex = index
      return
    }
    var next = candidates[Math.max(0, threadIndex) + direction]
    if (next) selectedKey = next.key
  }
  function refreshDetail() {
    if (active && thread) service.requestDetail(thread.envId, thread.id)
  }
  onPreferredKeyChanged: selectPreferred()
  onActiveChanged: {
    if (!active) { selectedKey = ""; return }
    selectPreferred()
    if (!thread) { waited = false; detailTimeout.restart() }
    refreshDetail()
  }
  onSelectedKeyChanged: {
    if (selectedKey && !thread) {
      waited = false
      detailTimeout.restart()
    }
  }
  onThreadKeyChanged: {
    requestIndex = 0
    waited = false
    if (threadKey || selectedKey) detailTimeout.restart()
    refreshDetail()
  }
  onRequestKeyChanged: {
    expanded = false
    if (commandScroll && commandScroll.contentItem) commandScroll.contentItem.contentY = 0
  }
  Component.onCompleted: if (active) { selectPreferred(); refreshDetail() }

  Timer { id: detailTimeout; interval: 4500; onTriggered: root.waited = true }
  Timer { interval: 30000; repeat: true; running: root.visible; onTriggered: root.refreshDetail() }

  component CardButton: Button {
    foreground: root.palette.strong
    accent: root.palette.focus
    bordered: true
    focusable: true
    fontFamily: root.palette.uiFamily
    fontSize: Typo.caption
  }

  Column {
    id: body
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(12)
    spacing: Style.space(8)

    RowLayout {
      width: parent.width
      spacing: Style.space(8)

      Text {
        visible: root.width >= Style.space(470)
        text: qsTr("Command approval")
        textFormat: Text.PlainText
        color: root.palette.muted
        font.family: root.palette.uiFamily
        font.pixelSize: Typo.bodySmall
        font.bold: true
      }

      Text {
        id: summary
        objectName: "islandApprovalSummary"
        Layout.fillWidth: true
        Layout.minimumWidth: 1
        text: root.actions && root.actions.busy ? root.actions.responseText
          : root.request ? root.singleLine || qsTr("Command details in T3")
          : !root.waited ? qsTr("Loading the command…") : root.thread
          ? qsTr("Open T3 to see the current request.") : qsTr("This request is no longer pending.")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.palette.strong
        font.family: Style.font.resolvedFamily || "monospace"
        font.pixelSize: Typo.bodySmall
        Accessible.name: root.thread ? root.thread.title + ", " + text : text

        HoverHandler { enabled: root.needsExpansion; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: root.needsExpansion; onTapped: root.expanded = !root.expanded }
      }

      Repeater {
        // Keep an in-progress click attached to the command the user saw.
        model: root.requestKey ? [root.requestKey] : []
        onItemAdded: (index, item) => root.actions = item
        onItemRemoved: (index, item) => { if (root.actions === item) root.actions = null }
        CommandApprovalActions {
          Layout.preferredWidth: buttonWidth
          service: root.service
          row: root.thread
          request: root.request
          compact: true
          allowAccept: !root.needsExpansion || root.expanded
          foreground: root.palette.strong
          accent: root.palette.focus
          muted: root.palette.muted
          fontFamily: root.palette.uiFamily
          onReviewRequested: root.expanded = true
        }
      }

      CardButton {
        visible: root.thread !== null && (!root.actions || !root.actions.canRespond
          || !root.actions.acceptOffered || root.actions.responseState === "error")
        text: qsTr("Open T3")
        onClicked: root.openInT3(root.thread)
      }
      CardButton {
        objectName: "previousIslandApproval"
        visible: root.canGoBack
        text: "‹"
        Accessible.name: qsTr("Previous request")
        onClicked: root.selectRelative(-1)
      }
      CardButton {
        objectName: "nextIslandApproval"
        visible: root.canGoNext
        text: "›"
        Accessible.name: qsTr("Next request")
        onClicked: root.selectRelative(1)
      }
    }

    TextMetrics { id: commandMetrics; font: summary.font; text: root.singleLine }

    Controls.ScrollView {
      id: commandScroll
      visible: root.expanded && !!root.request && root.request.prompt !== ""
      width: parent.width
      height: visible ? Math.min(root.commandHeight, commandText.implicitHeight + Style.space(16)) : 0
      contentWidth: availableWidth
      contentHeight: commandText.implicitHeight + Style.space(16)
      clip: true
      Controls.ScrollBar.horizontal.policy: Controls.ScrollBar.AlwaysOff

      background: Rectangle {
        radius: Style.space(8)
        gradient: Gradient {
          GradientStop { position: 0; color: root.palette.inset }
          GradientStop { position: 1; color: root.palette.card }
        }
        border.width: 1
        border.color: root.palette.rim
      }

      Text {
        id: commandText
        objectName: "islandApprovalCommand"
        x: Style.space(8)
        y: Style.space(8)
        width: Math.max(1, commandScroll.availableWidth - Style.space(24))
        text: root.request ? root.request.prompt : ""
        textFormat: Text.PlainText
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        color: root.palette.strong
        font.family: summary.font.family
        font.pixelSize: Typo.bodySmall
      }
    }
  }
}

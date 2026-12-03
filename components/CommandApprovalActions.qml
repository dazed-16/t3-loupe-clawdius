import QtQuick
import qs.Commons
import qs.Ui

Column {
  id: root

  property var service: null
  property var row: null
  property var request: null
  property color foreground: "white"
  property color accent: foreground
  property color muted: foreground
  property string fontFamily: Style.font.family
  property bool compact: false
  property bool allowAccept: true
  // Off where Y and N do nothing, such as the passive notice pill.
  property bool keyHints: true
  signal reviewRequested()

  readonly property var environment: service && row ? service.environment(row.envId) : null
  readonly property var decisions: request && request.commandDecisions ? request.commandDecisions : []
  readonly property bool canRespond: environment !== null && environment.canApproveCommands === true
    && row !== null && !row.stale && decisions.length > 0
  readonly property string responseState: canRespond ? service.approvalState(row, request.id) : ""
  readonly property bool busy: responseState === "sending" || responseState === "sent"
  readonly property bool acceptOffered: decisions.indexOf("accept") >= 0
  readonly property bool declineOffered: decisions.indexOf("decline") >= 0
  readonly property string responseText: responseState === "sending" ? qsTr("Sending decision…")
    : responseState === "sent" ? qsTr("Decision sent to T3")
    : responseState === "error" ? qsTr("Couldn’t confirm the decision. Check the request in T3.")
    : qsTr("Open T3 to review and approve the full command.")
  visible: canRespond
  spacing: Style.space(6)
  readonly property real buttonWidth: (acceptOffered ? approveButton.width : 0)
    + (declineOffered ? declineButton.implicitWidth : 0)
    + (acceptOffered && declineOffered ? choices.spacing : 0)

  function submit(decision) {
    if (!canRespond || busy || decisions.indexOf(decision) < 0) return
    if (decision === "accept" && !allowAccept) {
      reviewRequested()
      return
    }
    service.respondToCommand(row, request.id, decision, decision === "accept" ? request.prompt : undefined)
  }

  component DecisionButton: Button {
    foreground: root.foreground
    accent: root.accent
    bordered: true
    focusable: true
    fontFamily: root.fontFamily
    fontSize: Typo.caption
  }

  TextMetrics {
    id: approveLabel
    font.family: root.fontFamily
    font.pixelSize: Typo.caption
    text: root.keyHints ? qsTr("(Y) Approve") : qsTr("Approve")
  }
  TextMetrics {
    id: reviewLabel
    font: approveLabel.font
    text: root.keyHints ? qsTr("(Y) Review") : qsTr("Review")
  }

  Flow {
    id: choices
    width: parent.width
    spacing: Style.space(root.compact ? 5 : 8)
    enabled: !root.busy

    DecisionButton {
      id: approveButton
      objectName: "approveCommand"
      visible: root.acceptOffered
      // Keep the command's available width stable when "Review" becomes "Approve".
      width: root.compact ? Math.ceil(Math.max(approveLabel.advanceWidth, reviewLabel.advanceWidth)) + Style.space(24) : implicitWidth
      text: !root.compact ? qsTr("Approve once") : root.allowAccept ? approveLabel.text : reviewLabel.text
      onClicked: root.submit("accept")
    }

    DecisionButton {
      id: declineButton
      objectName: "declineCommand"
      visible: root.declineOffered
      text: root.compact && root.keyHints ? qsTr("(N) Decline") : qsTr("Decline")
      onClicked: root.submit("decline")
    }
  }

  Text {
    width: parent.width
    visible: !root.compact && (root.responseState !== "" || !root.acceptOffered)
    text: root.responseText
    textFormat: Text.PlainText
    wrapMode: Text.WordWrap
    color: root.muted
    font.family: root.fontFamily
    font.pixelSize: Typo.caption
  }
}

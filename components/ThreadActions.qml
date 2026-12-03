import QtQuick
import qs.Commons

// A thread's actions, each with its key (the keys work from anywhere in the panel; clicking does
// the same). Opening the full T3 app is primary; Quick Chat, copying the title and opening the PR
// are quieter. One line: where the full labels don't fit the width given, the short
// ones do; a label never wraps. The PR action comes last because not every thread has one, so the
// other two never move.
Item {
  id: root

  property var row: null
  property var colors: ({})
  property string fontFamily: Style.font.family
  property string monoFamily: "monospace"
  // How copying this thread's title just ended: "" | "ok" | "failed". Shown on the copy action.
  property string copyState: ""
  // Retrying a failed run: "" (not offered) | "ready" | "sending" | "sent" | "error" (Service.retryState).
  property string retryState: ""
  // The dropdown's expanded card has buttons for these actions.
  property bool secondary: true
  // The space the line keeps before the edge of what it sits in.
  property real margin: Style.space(16)

  signal actionRequested(string action)

  readonly property bool hasPr: row !== null && row !== undefined && !!row.pr && row.pr.url !== ""
  readonly property bool shortLabels: full.implicitWidth + margin > width

  implicitWidth: full.implicitWidth
  implicitHeight: shown.implicitHeight

  component Keys: Row {
    property bool short: false
    spacing: Style.space(16)
    // A failure's own fix comes first: it starts the thread again here, without opening T3.
    KeyAction {
      visible: root.retryState !== ""
      key: "R"; text: "retry"
      colors: root.colors; fontFamily: root.fontFamily; monoFamily: root.monoFamily
      feedback: root.retryState === "sending" ? "retrying…" : root.retryState === "sent" ? "✓ retried" : root.retryState === "error" ? "retry failed" : ""
      feedbackInk: root.retryState === "error" ? root.colors.attentionInk : root.colors.text
      onClicked: root.actionRequested("retry")
    }
    KeyAction {
      key: "o"; text: parent.short ? "T3 app" : "open T3 app"
      colors: root.colors; fontFamily: root.fontFamily; monoFamily: root.monoFamily
      onClicked: root.actionRequested("focus")
    }
    KeyAction {
      visible: root.secondary
      key: "c"; text: parent.short ? "chat" : "Quick Chat"; iconName: "message-circle"; quiet: true
      colors: root.colors; fontFamily: root.fontFamily; monoFamily: root.monoFamily
      onClicked: root.actionRequested("quickChat")
    }
    KeyAction {
      visible: root.secondary
      key: "t"; text: parent.short ? "title" : "copy title"; quiet: true
      colors: root.colors; fontFamily: root.fontFamily; monoFamily: root.monoFamily
      feedback: root.copyState === "ok" ? "✓ copied" : root.copyState === "failed" ? "copy failed" : ""
      feedbackInk: root.copyState === "failed" ? root.colors.attentionInk : root.colors.text
      onClicked: root.actionRequested("copy")
    }
    KeyAction {
      visible: root.secondary && root.hasPr
      key: "p"; text: parent.short ? "PR" : "open PR"; quiet: true
      colors: root.colors; fontFamily: root.fontFamily; monoFamily: root.monoFamily
      onClicked: root.actionRequested("pr")
    }
  }

  // Measured, not shown: the full labels' width decides which labels are used.
  Keys { id: full; opacity: 0; enabled: false; y: -10000 }
  Keys { id: shown; short: root.shortLabels }
}

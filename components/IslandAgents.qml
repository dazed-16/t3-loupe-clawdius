import QtQuick
import QtQuick.Controls
import qs.Commons
import "../lib/IslandModel.js" as Island

// A compact view of active subagents from the shell rows already in memory.
Item {
  id: root
  property QtObject palette
  property var service: null
  property bool active: true
  property string animationPack: "classic"
  property bool reduceMotion: false
  property int selection: 0
  property string selectionKey: ""
  signal threadRequested(string envId, string threadId)

  readonly property var agents: service ? Island.agents(service.rows || [], service.environments || [], service.details || ({})) : []
  readonly property var selectedAgent: agents[selection] || null
  implicitHeight: Math.min(Style.space(390), Math.max(Style.space(86), content.implicitHeight))
  onAgentsChanged: {
    var existing = agents.findIndex(function(agent) { return agent.key === selectionKey })
    selection = existing >= 0 ? existing : Math.max(0, Math.min(selection, agents.length - 1))
    selectionKey = agents[selection] ? agents[selection].key : ""
  }
  onSelectionKeyChanged: requestDelay.restart()
  onActiveChanged: if (active) requestDelay.restart()

  Timer {
    id: requestDelay
    interval: 180
    onTriggered: {
      var selected = root.selectedAgent
      if (root.active && selected && selected.openable && root.service)
        root.service.requestDetail(selected.envId, selected.id)
    }
  }

  function select(index) {
    selection = index
    selectionKey = agents[index] ? agents[index].key : ""
  }

  function handleKey(key) {
    if (!agents.length) return false
    if (key === Qt.Key_Up) { select(Math.max(0, selection - 1)); ensureVisible(); return true }
    if (key === Qt.Key_Down) { select(Math.min(agents.length - 1, selection + 1)); ensureVisible(); return true }
    if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      var item = agents[selection]
      if (item && item.openable) threadRequested(item.envId, item.id)
      return true
    }
    return false
  }
  function ensureVisible() {
    var item = entries.itemAt(selection)
    if (item) {
      if (item.y < scroll.contentItem.contentY) scroll.contentItem.contentY = item.y
      else if (item.y + item.height > scroll.contentItem.contentY + scroll.height)
        scroll.contentItem.contentY = item.y + item.height - scroll.height
    }
  }

  Column {
    id: content
    width: parent.width
    spacing: Style.space(10)
    Text {
      text: qsTr("Agents")
      textFormat: Text.PlainText
      color: root.palette.strong
      font.family: Style.font.family
      font.pixelSize: Typo.title
      font.bold: true
    }
    Text {
      visible: root.agents.length === 0
      width: parent.width
      text: root.service && root.service.known ? qsTr("No active agents") : qsTr("Waiting for active sessions")
      textFormat: Text.PlainText
      color: root.palette.muted
      font.family: Style.font.family
      font.pixelSize: Typo.body
    }
    ScrollView {
      id: scroll
      visible: root.agents.length > 0
      width: parent.width
      height: Math.min(Style.space(350), list.implicitHeight)
      clip: true
      ScrollBar.vertical.policy: ScrollBar.AsNeeded
      Column {
        id: list
        width: scroll.availableWidth
        spacing: Style.space(5)
        Repeater {
          id: entries
          model: root.agents
          delegate: Item {
            id: entry
            required property int index
            required property var modelData
            width: list.width
            height: Style.space(62)
            Rectangle {
              anchors.fill: parent
              radius: Style.space(10)
              color: root.palette.alpha(root.palette.fg, entry.index === root.selection ? 0.10 : 0.035)
              border.width: entry.index === root.selection ? 2 : 0
              border.color: root.palette.needsYou
            }
            Clawd {
              x: Style.space(10)
              anchors.verticalCenter: parent.verticalCenter
              unit: Style.space(2)
              allowWide: false
                mood: entry.modelData.state === "input" || entry.modelData.state === "plan" ? "waiting"
                  : entry.modelData.state === "queued" || entry.modelData.state === "waiting" || entry.modelData.state === "background" ? "thinking" : "typing"
              animationPack: root.animationPack
              animate: root.active && !root.reduceMotion
              color: root.palette.crab
            }
            Column {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(48)
              anchors.right: parent.right
              anchors.rightMargin: Style.space(12)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(2)
              Text {
                width: parent.width
                text: entry.modelData.title
                textFormat: Text.PlainText
                color: root.palette.strong
                font.family: Style.font.family
                font.pixelSize: Typo.body
                font.bold: true
                elide: Text.ElideRight
              }
              Text {
                width: parent.width
                text: [entry.modelData.role === "session" ? qsTr("Session") : qsTr("Subagent"), entry.modelData.provider, entry.modelData.model, entry.modelData.tool, entry.modelData.stateLabel].filter(Boolean).join(" · ")
                textFormat: Text.PlainText
                color: root.palette.muted
                font.family: Style.font.family
                font.pixelSize: Typo.caption
                elide: Text.ElideRight
              }
            }
            HoverHandler { cursorShape: entry.modelData.openable ? Qt.PointingHandCursor : Qt.ArrowCursor }
            TapHandler {
              onTapped: {
                root.select(entry.index)
                if (entry.modelData.openable) root.threadRequested(entry.modelData.envId, entry.modelData.id)
              }
            }
            Accessible.role: entry.modelData.openable ? Accessible.Button : Accessible.ListItem
            Accessible.name: entry.modelData.title + ", " + entry.modelData.provider
          }
        }
      }
    }
  }
}

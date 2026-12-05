import QtQuick
import qs.Commons
import ".." as Loupe
import "../lib/IslandModel.js" as Island
import "../lib/Store.js" as Store

Item {
  id: root
  required property QtObject palette
  property var service: null
  property var overview: ({ lead: null, rail: [] })
  property var notice: null
  property bool active: false
  property bool pinned: false
  property bool reduceMotion: false
  property string animationPack: "classic"
  property string view: "home"
  property string approvalKey: ""
  property bool approvalOnly: false
  property bool keyboardMode: false
  property real availableHeight: Style.space(600)
  onViewChanged: if (keyboardMode && active) forceActiveFocus()
  // Home actions: current thread/full, Needs you, Threads.
  property int homeSelection: 0

  signal launchRequested(var row)
  signal quickChatRequested(var row)

  Keys.onPressed: function(event) {
    if (!root.keyboardMode || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) return
    if (banner.visible && event.key === Qt.Key_Tab && !banner.keyboardFocused) {
      banner.focusAction()
      event.accepted = true
      return
    }
    event.accepted = true
    if (approval.visible && (event.key === Qt.Key_Y || event.key === Qt.Key_N)) {
      if (!event.isAutoRepeat) approval.handleKey(event.key)
      return
    }
    if (event.isAutoRepeat && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) return
    if (approval.visible && event.isAutoRepeat && (event.key === Qt.Key_Space || event.key === Qt.Key_Escape)) return
    if (approval.handleKey(event.key)) return
    if (root.approvalOnly) {
      if (event.key === Qt.Key_Escape) root.closeRequested()
      else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
        var step = event.key === Qt.Key_Right ? 1 : -1
        approval.selectRelative(Qt.application.layoutDirection === Qt.RightToLeft ? -step : step)
      } else event.accepted = false
      return
    }
    switch (event.key) {
    case Qt.Key_Escape:
      if (root.view === "agents" && featureLoader.item && featureLoader.item.handleKey(event.key)) return
      if (root.view !== "home") root.view = "home"
      else root.closeRequested()
      return
    case Qt.Key_H: root.view = "home"; return
    case Qt.Key_A: root.view = "agents"; return
    case Qt.Key_M: root.view = "music"; return
    case Qt.Key_U: root.view = "usage"; return
    case Qt.Key_1: root.view = "attention"; return
    case Qt.Key_4: root.view = "threads"; return
    case Qt.Key_Slash: root.openSearch(); return
    case Qt.Key_O:
      var selected = threadLoader.item ? threadLoader.item.currentThread : null
      if (root.view === "agents" && featureLoader.item) {
        var agent = featureLoader.item.selectedAgent
        if (agent && agent.openable) selected = agent
      }
      root.launchRequested(selected || root.overview.lead)
      return
    case Qt.Key_C:
      var chatRow = threadLoader.item ? threadLoader.item.currentThread : null
      if (root.view === "home" && islandHome.current) chatRow = islandHome.current
      if (root.view === "agents" && featureLoader.item && featureLoader.item.selectedAgent) chatRow = featureLoader.item.selectedAgent
      root.quickChatRequested(chatRow || root.overview.lead)
      return
    }
    if (root.view === "agents" && featureLoader.item && featureLoader.item.handleKey(event.key)) return
    var threadPanel = threadLoader.item
    if (threadPanel && threads.visible) {
      if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
        threadPanel.moveCursor(event.key === Qt.Key_Up ? -1 : 1)
        return
      }
      if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
        threadPanel.activate(threadPanel.visible_[threadPanel.cursor])
        return
      }
    }
    if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
      root.cycleView(event.key === Qt.Key_Right ? 1 : -1)
    } else if (root.view === "home" && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
      var direction = event.key === Qt.Key_Down ? 1 : -1
      root.homeSelection = (root.homeSelection + direction + 3) % 3
    } else if (root.view === "home" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
      root.activateHomeSelection()
    } else if (root.view === "usage" && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
      var offset = event.key === Qt.Key_Up ? -Style.space(60) : Style.space(60)
      usage.contentY = Math.max(0, Math.min(usage.contentHeight - usage.height, usage.contentY + offset))
    } else if (root.view === "usage" && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
      root.fullRequested()
    } else {
      event.accepted = false
    }
  }

  function openSearch() {
    view = "threads"
    Qt.callLater(function() {
      if (root.active && root.view === "threads" && threadLoader.item) threadLoader.item.focusSearch()
    })
  }

  function cycleView(direction) {
    var views = ["home", "attention", "threads", "agents", "usage", "music"]
    var index = views.indexOf(view)
    if (index < 0) index = 0
    var rtl = Qt.application.layoutDirection === Qt.RightToLeft
    var step = rtl ? -direction : direction
    view = views[(index + step + views.length) % views.length]
  }

  function activateHomeSelection() {
    switch (homeSelection) {
    case 0:
      if (overview.lead) threadRequested(overview.lead.key)
      else fullRequested()
      break
    case 1: view = "attention"; break
    case 2: view = "threads"; break
    }
  }

  signal threadRequested(string key)
  signal fullRequested()
  signal noticeActivated()
  signal noticeDismissed()
  signal closeRequested()

  readonly property var counts: service ? Store.tally(service.rows) : ({ needs: 0, working: 0 })
  readonly property var meters: service ? Island.providers(service.environments) : []
  readonly property bool showNavLabels: width >= Style.space(590)
  readonly property real navButtonWidth: Math.max(1, (width - Style.space(22)) / 6)
  readonly property bool noticeHovered: banner.hovered
  readonly property bool noticeFocused: banner.keyboardFocused
  implicitHeight: layout.implicitHeight + 1

  component NavButton: Rectangle {
    id: navButton
    objectName: "islandNav:" + icon
    property string icon: ""
    property string label: ""
    property bool selected: false
    property bool compact: false
    property bool keyboardHighlighted: false
    signal activated()
    width: compact ? Style.space(34) : root.navButtonWidth
    height: Style.space(36)
    radius: height / 2
    color: selected ? root.palette.selected : hover.hovered ? root.palette.secondary : "transparent"
    border.width: 1
    border.color: keyboardHighlighted ? root.palette.focus : root.palette.rim
    Row {
      anchors.centerIn: parent
      spacing: Style.space(6)
      LucideIcon {
        anchors.verticalCenter: parent.verticalCenter
        name: navButton.icon
        size: Style.space(16)
        color: navButton.selected ? root.palette.strong : root.palette.fg
      }
      Text {
        visible: root.showNavLabels && !navButton.compact
        anchors.verticalCenter: parent.verticalCenter
        text: navButton.label
        textFormat: Text.PlainText
        font.family: root.palette.uiFamily
        font.pixelSize: Typo.bodySmall
        font.bold: navButton.selected
        color: root.palette.strong
      }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: navButton.activated() }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: navButton.activated()
  }

  Column {
    id: layout
    width: parent.width
    spacing: Style.space(10)

    NoticeCard {
      id: banner
      width: parent.width
      height: implicitHeight
      visible: !root.approvalOnly && !!notice
      notice: root.notice
      keyboardEnabled: root.keyboardMode
      service: root.service
      animationPack: root.animationPack
      colors: root.service ? root.service.theme.popup : ({})
      islandPalette: root.palette
      reduceMotion: root.reduceMotion
      onActivated: root.noticeActivated()
      onDismissed: root.noticeDismissed()
    }

    Item {
      visible: !root.approvalOnly
      width: parent.width
      height: Style.space(34)

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        text: qsTr("Clawd Watch")
        textFormat: Text.PlainText
        font.family: root.palette.uiFamily
        font.pixelSize: Typo.title
        font.bold: true
        color: root.palette.strong
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(12)
        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.width >= Style.space(440) && root.counts.needs > 0
          text: qsTr("%1 needs you").arg(root.counts.needs)
          textFormat: Text.PlainText
          font.family: root.palette.uiFamily
          font.pixelSize: Typo.bodySmall
          color: root.palette.needsYouText
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.width >= Style.space(330) && root.counts.working > 0
          text: qsTr("%1 working").arg(root.counts.working)
          textFormat: Text.PlainText
          font.family: root.palette.uiFamily
          font.pixelSize: Typo.bodySmall
          color: root.palette.muted
        }
        NavButton {
          visible: root.pinned
          compact: true
          icon: "x"
          label: qsTr("Close")
          onActivated: root.closeRequested()
        }
      }
    }

    Rectangle {
      visible: !root.approvalOnly
      width: parent.width
      height: Style.space(46)
      radius: height / 2
      gradient: Gradient {
        GradientStop { position: 0; color: root.palette.glassTop }
        GradientStop { position: 1; color: root.palette.glassBottom }
      }
      SoftLift { palette: root.palette; radius: parent.radius; depth: 0.7 }
      Row {
        anchors.centerIn: parent
        spacing: Style.space(2)
        NavButton {
          icon: "house"
          label: qsTr("Home")
          selected: root.view === "home"
          keyboardHighlighted: root.keyboardMode && root.view === "home" && root.homeSelection === 0
          onActivated: root.view = "home"
        }
        NavButton {
          icon: "message-circle"
          label: qsTr("Needs you")
          selected: root.view === "attention"
          keyboardHighlighted: root.keyboardMode && (selected || (root.view === "home" && root.homeSelection === 1))
          onActivated: root.view = "attention"
        }
        NavButton {
          icon: "layers"
          label: qsTr("Threads")
          selected: root.view === "threads"
          keyboardHighlighted: root.keyboardMode && (selected || (root.view === "home" && root.homeSelection === 2))
          onActivated: root.view = "threads"
        }
        NavButton {
          icon: "bot"
          label: qsTr("Agents")
          selected: root.view === "agents"
          keyboardHighlighted: root.keyboardMode && root.view === "agents"
          onActivated: root.view = "agents"
        }
        NavButton {
          icon: "gauge"
          label: qsTr("Usage")
          selected: root.view === "usage"
          keyboardHighlighted: root.keyboardMode && root.view === "usage"
          onActivated: root.view = "usage"
        }
        NavButton {
          icon: "music"
          label: qsTr("Music")
          selected: root.view === "music"
          keyboardHighlighted: root.keyboardMode && root.view === "music"
          onActivated: root.view = "music"
        }
      }
    }

    IslandApproval {
      id: approval
      width: parent.width
      height: implicitHeight
      active: root.active && root.pinned && root.view === "home"
      showWhenEmpty: root.approvalOnly
      preferredKey: root.approvalKey
      palette: root.palette
      service: root.service
      commandHeight: Math.max(Style.space(48), Math.min(Style.space(144), root.availableHeight - Style.space(root.approvalOnly ? 64 : 245)))
      onOpenInT3: row => root.launchRequested(row)
    }

    IslandHome {
      width: parent.width
      height: implicitHeight
      visible: !root.approvalOnly && root.view === "home" && !approval.visible
      palette: root.palette
      service: root.service
      overview: root.overview
      animationPack: root.animationPack
      active: root.active && visible
      animate: !root.reduceMotion
      onThreadRequested: key => root.threadRequested(key)
      onUsageRequested: root.view = "usage"
      onSessionsRequested: root.view = "threads"
    }


    Loader {
      id: featureLoader
      visible: active
      active: root.active && (root.view === "agents" || root.view === "music")
      width: parent.width
      height: item ? item.implicitHeight : 0
      sourceComponent: root.view === "agents" ? agentsView : musicView
    }

    Component {
      id: agentsView
      IslandAgents {
        palette: root.palette
        service: root.service
        active: root.active
        animationPack: root.animationPack
        reduceMotion: root.reduceMotion
        onThreadRequested: (envId, threadId) => root.threadRequested(envId + ":" + threadId)
      }
    }

    Component {
      id: musicView
      IslandMusic {
        palette: root.palette
        service: root.service
        active: root.active
        reduceMotion: root.reduceMotion
      }
    }

    Rectangle {
      id: threads
      visible: root.view === "threads" || root.view === "attention"
      width: parent.width
      height: threadLoader.item ? Math.min(
        Math.max(Style.space(160), root.availableHeight - y - (keyHelp.visible ? keyHelp.implicitHeight + layout.spacing : 0)),
        threadLoader.item.implicitHeight + Style.space(24)) : Style.space(210)
      radius: Style.space(24)
      border.color: root.palette.hairline
      border.width: 1
      color: root.palette.inset
      Loader {
        id: threadLoader
        anchors.fill: parent
        anchors.margins: Style.space(12)
        active: root.active && threads.visible
        sourceComponent: Loupe.ThreadsPanel {
          service: root.service
          opened: root.active
          reduceMotion: root.reduceMotion
          keyboardAvailable: root.keyboardMode
          showFooter: false
          showHeader: false
          searchReturnFocus: root.keyboardMode ? root : keyCatcher
          animationPack: root.animationPack
          onCloseRequested: root.closeRequested()
          Component.onCompleted: setFilter(root.view === "attention" ? "attention" : "all")
        }
      }
      Connections {
        target: root
        function onViewChanged() {
          if (threads.visible && threadLoader.item) threadLoader.item.setFilter(root.view === "attention" ? "attention" : "all")
        }
      }
    }

    Flickable {
      id: usage
      visible: root.view === "usage"
      width: parent.width
      height: Math.min(Style.space(410), usageGrid.implicitHeight)
      contentHeight: usageGrid.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      Grid {
        id: usageGrid
        width: parent.width
        columns: Math.max(1, Math.floor(width / Style.space(255)))
        spacing: Style.space(12)
        Repeater {
          model: root.meters.length ? root.meters : [null]
          Column {
            required property var modelData
            width: (usageGrid.width - (usageGrid.columns - 1) * usageGrid.spacing) / usageGrid.columns
            spacing: Style.space(6)
            Text {
              visible: parent.modelData !== null
              width: parent.width
              text: parent.modelData ? parent.modelData.provider.name : ""
              textFormat: Text.PlainText
              elide: Text.ElideRight
              color: root.palette.fg
              font.family: Style.font.family
              font.pixelSize: Typo.bodySmall
            }
            IslandLimits {
              width: parent.width
              height: implicitHeight
              palette: root.palette
              entry: parent.modelData
              now: root.service ? root.service.now : 0
              reduceMotion: root.reduceMotion
              onActivated: root.fullRequested()
            }
          }
        }
      }
    }

    Text {
      id: keyHelp
      visible: root.keyboardMode && !root.approvalOnly
      width: parent.width
      textFormat: Text.PlainText
      wrapMode: Text.WordWrap
      color: root.palette.muted
      font.family: root.palette.uiFamily
      font.pixelSize: Typo.bodySmall
      text: qsTr("←/→ Views · ↑/↓ Select or scroll · Enter Open · Esc Back or close")
        + "\n" + qsTr("H Home · 1 Needs you · 4 Threads · A Agents · U Usage · M Music · / Search · C Quick chat · O Open T3 app")
    }
  }
}

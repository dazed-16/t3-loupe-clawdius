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

  signal threadRequested(string key)
  signal fullRequested()
  signal searchRequested()
  signal noticeActivated()
  signal noticeDismissed()
  signal closeRequested()

  readonly property var counts: service ? Store.tally(service.rows) : ({ needs: 0, working: 0 })
  readonly property var meters: service ? Island.providers(service.environments) : []
  readonly property var toolTimers: service && service.toolsClock ? service.toolsClock : null
  readonly property int navSize: Math.min(Style.space(39), Math.max(22, Math.floor((width - Style.space(42)) / (pinned ? 9 : 8))))
  readonly property bool noticeHovered: banner.hovered
  implicitHeight: layout.implicitHeight + 1

  component NavButton: Rectangle {
    id: navButton
    property string icon: ""
    property string label: ""
    property bool selected: false
    signal activated()
    width: root.navSize
    height: width
    radius: width / 2
    color: selected || hover.hovered ? root.palette.secondary : "transparent"
    LucideIcon {
      anchors.centerIn: parent
      name: navButton.icon
      size: Style.space(17)
      color: navButton.selected ? root.palette.strong : root.palette.fg
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: navButton.activated() }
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
      visible: !!notice
      notice: root.notice
      animationPack: root.animationPack
      colors: root.service ? root.service.theme.popup : ({})
      islandPalette: root.palette
      reduceMotion: root.reduceMotion
      onActivated: root.noticeActivated()
      onDismissed: root.noticeDismissed()
    }

    Item {
      width: parent.width
      height: Style.space(48)
      Row {
        id: nav
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(3)
        NavButton {
          icon: "house"
          label: qsTr("Home")
          selected: root.view === "home"
          onActivated: root.view = "home"
        }
        NavButton {
          icon: "message-circle"
          label: qsTr("Needs you")
          selected: root.view === "attention"
          onActivated: root.view = "attention"
        }
        NavButton {
          icon: "layers"
          label: qsTr("Threads")
          selected: root.view === "threads"
          onActivated: root.view = "threads"
        }
        NavButton {
          icon: "search"
          label: qsTr("Search threads")
          onActivated: root.searchRequested()
        }
        NavButton {
          icon: "calendar-days"
          label: qsTr("Calendar")
          selected: root.view === "calendar"
          onActivated: root.view = "calendar"
        }
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(8)
        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.width >= Style.space(540) && root.counts.needs > 0
          text: qsTr("%1 needs you").arg(root.counts.needs)
          textFormat: Text.PlainText
          color: root.palette.needsYouText
          font.family: Style.font.family
          font.pixelSize: Typo.body
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.width >= Style.space(540) && root.counts.needs > 0
          text: "·"
          textFormat: Text.PlainText
          color: root.palette.muted
          font.family: Style.font.family
          font.pixelSize: Typo.body
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.width >= Style.space(540)
          text: qsTr("%1 working").arg(root.counts.working)
          textFormat: Text.PlainText
          color: root.palette.fg
          font.family: Style.font.family
          font.pixelSize: Typo.body
        }
        NavButton {
          icon: "gauge"
          label: qsTr("Usage limits")
          selected: root.view === "usage"
          onActivated: root.view = "usage"
        }
        NavButton {
          icon: "timer"
          label: qsTr("Timers and alarms")
          selected: root.view === "timers"
          onActivated: root.view = "timers"

          Rectangle {
            visible: !!root.toolTimers && root.toolTimers.entries.length > 0
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Style.space(5)
            width: Style.space(6)
            height: width
            radius: width / 2
            color: root.palette.crab
          }
        }
        NavButton {
          icon: "external-link"
          label: qsTr("Open full T3 Loupe")
          onActivated: root.fullRequested()
        }
        NavButton {
          visible: root.pinned
          icon: "x"
          label: qsTr("Close")
          onActivated: root.closeRequested()
        }
      }
    }

    IslandHome {
      width: parent.width
      height: implicitHeight
      visible: root.view === "home"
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

    Rectangle {
      visible: root.view === "calendar" || root.view === "timers"
      width: Math.min(parent.width, Style.space(430))
      height: utilityLoader.item ? utilityLoader.item.implicitHeight + Style.space(36) : 0
      anchors.horizontalCenter: parent.horizontalCenter
      radius: Style.space(24)
      color: root.palette.card
      border.color: root.palette.hairline
      border.width: 1

      Loader {
        id: utilityLoader
        anchors.fill: parent
        anchors.margins: Style.space(18)
        active: parent.visible
        sourceComponent: root.view === "calendar" ? calendarView : timersView
      }
    }

    Component {
      id: calendarView
      IslandCalendar {
        pal: root.palette
        now: root.service ? root.service.now : Date.now()
      }
    }

    Component {
      id: timersView
      IslandTimers {
        pal: root.palette
        timers: root.toolTimers ? root.toolTimers.entries : []
        ready: !!root.toolTimers && root.toolTimers.ready
        error: root.toolTimers ? root.toolTimers.error : qsTr("Timer service is unavailable.")
        now: root.service ? Math.max(root.service.now, root.toolTimers ? root.toolTimers.now : 0) : Date.now()
        onAdded: (kind, label, at, len) => root.toolTimers.add(kind, label, at, len)
        onCancelled: id => root.toolTimers.cancel(id)
      }
    }

    Rectangle {
      id: threads
      visible: root.view === "threads" || root.view === "attention"
      width: parent.width
      height: threadLoader.item ? Math.min(Style.space(400), threadLoader.item.implicitHeight + Style.space(24)) : Style.space(210)
      radius: Style.space(24)
      border.color: root.palette.hairline
      border.width: 1
      color: root.palette.card
      Loader {
        id: threadLoader
        anchors.fill: parent
        anchors.margins: Style.space(12)
        active: threads.visible
        sourceComponent: Loupe.ThreadsPanel {
          service: root.service
          opened: root.active
          reduceMotion: root.reduceMotion
          keyboardAvailable: false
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
              text: parent.modelData ? parent.modelData.provider.name + "  ·  " + parent.modelData.environment.label : ""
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
  }
}

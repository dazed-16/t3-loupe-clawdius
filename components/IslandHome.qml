import QtQuick
import QtQuick.Shapes
import qs.Commons
import "../lib/Format.js" as Format
import "../lib/IslandModel.js" as Island
import "../lib/Store.js" as Store

Item {
  id: root
  required property QtObject palette
  property var service: null
  property var overview: ({ lead: null, rail: [] })
  property bool animate: true
  property string animationPack: "classic"
  property bool active: true
  property string peekKey: ""
  signal threadRequested(string key)
  signal usageRequested()
  signal sessionsRequested()

  readonly property var current: overview.rail.find(function(row) { return row.key === peekKey }) || overview.lead
  readonly property string currentKey: current ? current.key : ""
  readonly property var detail: current && service ? service.details[current.key] || null : null
  readonly property real now: service ? service.now : 0
  readonly property bool connected: !!service && service.known
  readonly property string mood: !connected ? "sleep" : Island.pose(current, detail, now)
  readonly property string badge: !current ? "" : mood === "sleep" ? "limited"
    : mood === "waiting" || mood === "failed" || mood === "done" ? mood : "working"
  readonly property var pending: detail && detail.pending ? detail.pending[0] : null
  readonly property var steps: (detail && detail.activity ? detail.activity : current ? current.activity || [] : []).slice(-3)
  readonly property string rawRequest: String(pending ? pending.prompt || (pending.questions && pending.questions[0] ? pending.questions[0].question : "")
    : current && mood === "failed" ? current.error || "" : "").replace(/\s+/g, " ").slice(0, 260)
  readonly property var meters: service ? Island.providers(service.environments) : []
  readonly property var selectedMeter: meters.find(function(entry) {
    return current && entry.sources.some(function(source) {
      return source.environment.id === current.envId && source.provider.id === current.provider
    })
  }) || meters[0] || null
  readonly property bool wide: width >= Style.space(670)
  readonly property int gap: Style.space(12)
  readonly property int sideWidth: wide ? Style.space(268) : 0
  readonly property color stateColor: badge === "waiting" ? palette.needsYou : badge === "failed" ? palette.failed
    : badge === "limited" ? palette.limit : badge === "done" ? palette.done : palette.crab
  implicitHeight: Math.max(Style.space(172), heroBody.implicitHeight + Style.space(34), wide ? limits.implicitHeight : 0)

  function requestCurrent() {
    if (active && current && service) service.requestDetail(current.envId, current.id)
  }
  onCurrentKeyChanged: detailDelay.restart()
  onActiveChanged: {
    peekKey = ""
    if (active) detailDelay.restart()
  }
  Timer { id: detailDelay; interval: 150; onTriggered: root.requestCurrent() }
  Component.onCompleted: detailDelay.restart()

  Rectangle {
    id: hero
    width: parent.width - (root.wide ? root.sideWidth + root.gap : 0)
    height: parent.height
    radius: Style.space(18)
    gradient: Gradient {
      GradientStop { position: 0; color: root.palette.raised }
      GradientStop { position: 1; color: root.palette.card }
    }
    border.color: root.palette.line
    border.width: 1

    Shape {
      id: glow
      anchors.fill: parent
      anchors.margins: 1
      visible: !!root.current
      preferredRendererType: Shape.CurveRenderer
      ShapePath {
        strokeWidth: 0
        strokeColor: "transparent"
        fillGradient: RadialGradient {
          centerX: glow.width * 0.34
          centerY: glow.height * 1.5
          centerRadius: glow.height * 1.3
          focalX: centerX
          focalY: centerY
          GradientStop { position: 0.0; color: root.palette.alpha(root.stateColor, 0.21) }
          GradientStop { position: 1.0; color: root.palette.alpha(root.stateColor, 0) }
        }
        PathRectangle { width: glow.width; height: glow.height; radius: Math.max(0, hero.radius - 1) }
      }
    }

    IslandCrab {
      id: actor
      x: Style.space(root.wide ? 31 : 23)
      anchors.verticalCenter: parent.verticalCenter
      pal: root.palette
      unit: Math.max(2, Math.round(Style.space(root.width < Style.space(460) ? 3 : 6)))
      mood: root.mood
      animationPack: root.animationPack
      large: true
      badge: root.badge
      count: root.badge === "waiting" && root.service ? Store.tally(root.service.rows).needs : 0
      color: root.mood === "idle" || root.mood === "sleep" || root.mood === "failed" ? root.palette.idleCrab : root.palette.crab
      sweat: !!root.selectedMeter && root.selectedMeter.provider.windows.some(function(w) { return w.usedPercent >= 90 })
      animate: root.active && root.animate

      Repeater {
        model: root.mood === "done" || (root.mood === "sleep" && root.connected && !actor.usingPack) ? 3 : 0
        Text {
          id: particle
          required property int index
          property real phase: index / 3
          x: actor.width * (0.55 + index * 0.17) + phase * Style.space(6)
          y: -Style.space(5) - index * Style.space(5) - phase * Style.space(14)
          opacity: root.animate ? Math.sin(phase * Math.PI) : 0.7
          text: root.mood === "done" ? "✦" : "z"
          textFormat: Text.PlainText
          color: root.mood === "done" ? root.palette.crab : root.palette.limit
          font.family: Style.font.family
          font.pixelSize: Typo.body + index
          font.bold: true
          Timer {
            interval: 80
            running: root.active && root.animate
            repeat: true
            onTriggered: particle.phase = (particle.phase + 0.05) % 1
          }
        }
      }
    }

    Column {
      id: heroBody
      x: actor.x + actor.width + Style.space(root.wide ? 26 : 16)
      width: Math.max(1, (rail.visible ? rail.x : hero.width) - x - Style.space(16))
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(9)

      Text {
        width: parent.width
        text: root.current ? [root.current.project, root.service?.environment(root.current.envId)?.label].filter(Boolean).join("  ·  ")
          : qsTr("T3 Code")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.palette.muted
        font.family: root.palette.uiFamily
        font.pixelSize: Typo.bodySmall
      }

      Text {
        width: parent.width
        text: root.current ? root.current.title : root.connected ? qsTr("Nothing needs you") : qsTr("Connecting to T3 Code")
        textFormat: Text.PlainText
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: 2
        elide: Text.ElideRight
        color: root.palette.strong
        font.family: root.palette.uiFamily
        font.pixelSize: Typo.title + Style.space(3)
        font.bold: true
      }

      Rectangle {
        visible: root.rawRequest !== ""
        width: Math.min(parent.width, requestLine.implicitWidth + Style.space(20))
        height: requestLine.implicitHeight + Style.space(12)
        radius: Style.space(11)
        color: root.palette.well
        border.color: root.palette.hairline
        border.width: 1
        Text {
          id: requestLine
          anchors.fill: parent
          anchors.margins: Style.space(6)
          text: root.rawRequest
          textFormat: Text.PlainText
          elide: Text.ElideRight
          color: root.palette.strong
          font.family: Style.font.family
          font.pixelSize: Typo.bodySmall
        }
      }

      Repeater {
        model: root.mood === "typing" || root.mood === "thinking" ? root.steps : []
        Item {
          required property var modelData
          width: heroBody.width
          height: Math.max(stepText.implicitHeight, stepIcon.height)
          LucideIcon {
            id: stepIcon
            anchors.verticalCenter: parent.verticalCenter
            name: parent.modelData.status === "completed" ? "check" : parent.modelData.icon || "circle-dot"
            color: parent.modelData.status === "running" ? root.palette.crab : root.palette.muted
            size: Style.space(12)
          }
          Text {
            id: stepText
            anchors.left: stepIcon.right
            anchors.leftMargin: Style.space(7)
            anchors.right: parent.right
            text: parent.modelData.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: parent.modelData.status === "running" ? root.palette.strong : root.palette.muted
            font.family: Style.font.family
            font.pixelSize: Typo.bodySmall
          }
        }
      }

      Text {
        visible: !!root.current
        width: parent.width
        text: root.current ? (root.mood === "done" ? qsTr("Done") : Store.stateLabel(root.current)) + (root.current.state === "limited" && root.current.usageResetAt
          ? "  ·  " + qsTr("resets %1").arg(Format.until(root.current.usageResetAt, root.now)) : "") : ""
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.badge === "waiting" ? root.palette.needsYouText : root.palette.muted
        font.family: Style.font.family
        font.pixelSize: Typo.caption
      }

      Rectangle {
        width: Math.min(parent.width, actionLabel.implicitWidth + Style.space(25))
        height: Style.space(31)
        radius: height / 2
        color: root.palette.primary
        Text {
          id: actionLabel
          anchors.centerIn: parent
          text: root.current ? qsTr("Open thread") : qsTr("View threads")
          textFormat: Text.PlainText
          color: root.palette.primaryInk
          font.family: root.palette.uiFamily
          font.pixelSize: Typo.bodySmall
          font.bold: true
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler {
          onTapped: root.current ? root.threadRequested(root.current.key) : root.sessionsRequested()
        }
        Accessible.role: Accessible.Button
        Accessible.name: actionLabel.text
      }
    }

    Column {
      id: rail
      visible: hero.width >= Style.space(405) && root.overview.rail.length > 0
      anchors.right: parent.right
      anchors.rightMargin: Style.space(9)
      anchors.top: parent.top
      anchors.topMargin: Style.space(14)
      width: Style.space(57)
      spacing: Style.space(3)

      Repeater {
        model: root.overview.rail.slice(0, 4)
        Item {
          id: railItem
          required property var modelData
          width: rail.width
          height: Style.space(30)
          IslandCrab {
            anchors.centerIn: parent
            pal: root.palette
            unit: Math.max(1, Math.round(Style.space(2)))
            mood: Island.pose(railItem.modelData, null, root.now)
            animationPack: root.animationPack
            color: mood === "idle" || mood === "failed" || mood === "sleep" ? root.palette.idleCrab : root.palette.crab
            animate: root.active && root.animate
          }
          HoverHandler {
            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: {
              if (hovered) root.peekKey = railItem.modelData.key
              else if (root.peekKey === railItem.modelData.key) root.peekKey = ""
            }
          }
          TapHandler { onTapped: root.threadRequested(railItem.modelData.key) }
          Accessible.role: Accessible.Button
          Accessible.name: modelData.title
        }
      }
    }

    Rectangle {
      visible: rail.visible
      x: rail.x - Style.space(5)
      y: Style.space(10)
      width: 1
      height: parent.height - y * 2
      color: root.palette.hairline
    }
  }

  IslandLimits {
    id: limits
    visible: root.wide
    anchors.right: parent.right
    width: root.sideWidth
    height: parent.height
    palette: root.palette
    entry: root.selectedMeter
    now: root.now
    reduceMotion: !root.animate
    onActivated: root.usageRequested()
  }
}

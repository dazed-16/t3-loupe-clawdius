import QtQuick
import qs.Commons
import "../lib/Format.js" as Format
import "../lib/Store.js" as Store

Rectangle {
  id: root
  required property QtObject palette
  property var entry: null
  property real now: 0
  property bool reduceMotion: false
  signal activated()

  readonly property var windows: entry ? entry.provider.windows.filter(function(w) {
    return typeof w.usedPercent === "number"
  }).slice(0, 2) : []

  radius: Style.space(18)
  gradient: Gradient {
    GradientStop { position: 0; color: root.palette.raised }
    GradientStop { position: 1; color: root.palette.card }
  }
  implicitHeight: content.implicitHeight + Style.space(36)

  SoftLift { palette: root.palette; radius: root.radius }

  Column {
    id: content
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: Style.space(19)
    spacing: Style.space(12)

    Item {
      width: parent.width
      height: Math.max(title.implicitHeight, stats.implicitHeight)
      Text {
        id: title
        text: qsTr("Limits")
        textFormat: Text.PlainText
        color: root.palette.muted
        font.family: root.palette.uiFamily
        font.pixelSize: Style.font.caption
        font.bold: true
      }
      Text {
        id: stats
        anchors.right: parent.right
        text: qsTr("Stats")
        textFormat: Text.PlainText
        color: root.palette.muted
        font.family: root.palette.uiFamily
        font.pixelSize: Style.font.caption
      }
    }

    Repeater {
      model: root.windows
      Column {
        id: meter
        required property var modelData
        readonly property real used: Math.min(1, Math.max(0, modelData.usedPercent / 100))
        readonly property real span: modelData.durationMins * 60000
        readonly property real pace: span > 0 && modelData.resetsAt > root.now
          ? Math.max(0, Math.min(1, 1 - (modelData.resetsAt - root.now) / span)) : -1
        width: parent.width
        spacing: Style.space(6)
        Item {
          width: parent.width
          height: amount.implicitHeight
          Text {
            anchors.left: parent.left
            anchors.right: amount.left
            anchors.rightMargin: Style.space(6)
            text: Store.windowLabel(meter.modelData, false)
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: root.palette.strong
            font.family: root.palette.uiFamily
            font.pixelSize: Typo.body
          }
          Text {
            id: amount
            anchors.right: parent.right
            text: Math.round(meter.used * 100) + "%"
            textFormat: Text.PlainText
            color: meter.used >= 0.9 ? root.palette.failed : root.palette.strong
            font.family: root.palette.uiFamily
            font.pixelSize: Typo.body
          }
        }
        Rectangle {
          width: parent.width
          height: Style.space(6)
          radius: height / 2
          color: root.palette.inset
          border.width: 1
          border.color: root.palette.rim

          Rectangle {
            width: parent.width * meter.used
            height: parent.height
            radius: height / 2
            color: meter.used >= 0.9 ? root.palette.failed
              : meter.pace >= 0 && meter.used > meter.pace ? root.palette.crab : root.palette.fg
            Behavior on width {
              enabled: !root.reduceMotion
              NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
            }
          }
          Rectangle {
            visible: meter.pace >= 0
            x: Math.max(0, Math.min(parent.width - width, parent.width * meter.pace))
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(2)
            height: Style.space(8)
            radius: 1
            color: root.palette.muted
          }
        }
        Text {
          width: parent.width
          text: meter.modelData.resetsAt ? qsTr("resets %1").arg(Format.until(meter.modelData.resetsAt, root.now)) : ""
          textFormat: Text.PlainText
          elide: Text.ElideRight
          color: root.palette.muted
          font.family: root.palette.uiFamily
          font.pixelSize: Style.font.caption
        }
      }
    }

    Text {
      visible: root.windows.length === 0
      width: parent.width
      text: qsTr("No usage data yet.")
      textFormat: Text.PlainText
      wrapMode: Text.Wrap
      color: root.palette.muted
      font.family: root.palette.uiFamily
      font.pixelSize: Typo.body
    }
  }
  HoverHandler { cursorShape: Qt.PointingHandCursor }
  TapHandler { onTapped: root.activated() }
  Accessible.role: Accessible.Button
  Accessible.name: qsTr("Usage limits")
  Accessible.onPressAction: root.activated()
}

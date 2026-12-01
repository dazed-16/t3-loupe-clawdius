import QtQuick
import qs.Commons
import "../lib/Calendar.js" as Calendar

// Month grid with ISO week numbers. The arrows or wheel change the month, and the title jumps to today.
Item {
  id: root

  property QtObject pal
  property string fontFamily: Style.font.family
  property double now: Date.now()
  readonly property var today: new Date(now)
  readonly property string todayKey: Calendar.dateKey(today.getFullYear(), today.getMonth(), today.getDate())
  property int year: today.getFullYear()
  property int month: today.getMonth()
  readonly property var grid: Calendar.monthGrid(year, month, todayKey)
  readonly property real cell: width / 8
  readonly property int rowH: Style.space(24)
  readonly property int headGap: Style.space(8)
  readonly property int dayNamesH: Style.space(18)
  readonly property var locale: Qt.locale(I18n.formatLocale)

  implicitHeight: Style.space(28) + headGap + dayNamesH + rowH * 6

  function step(delta) {
    var m = Calendar.stepMonth(year, month, delta)
    year = m.year
    month = m.month
  }

  function reset() {
    year = today.getFullYear()
    month = today.getMonth()
  }

  // Back on this month when the card comes back, and when the day rolls over.
  onVisibleChanged: if (visible) reset()
  onTodayKeyChanged: reset()

  component Label: Text {
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: root.pal.muted
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  // ---- The month
  Item {
    id: calendar
    width: parent.width
    height: parent.height

    Item {
      id: head
      width: parent.width
      height: Style.space(28)

      Text {
        width: Math.min(implicitWidth, steps.x - Style.space(4))
        anchors.verticalCenter: parent.verticalCenter
        text: new Date(root.year, root.month, 1).toLocaleDateString(root.locale, "MMMM yyyy")
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.pal.strong
        font.family: root.fontFamily
        font.pixelSize: Style.font.body
        font.bold: true

        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.reset()
        }
      }

      Row {
        id: steps
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(2)

        Repeater {
          model: [-1, 1]

          Rectangle {
            required property int modelData
            width: Style.space(22)
            height: Style.space(22)
            radius: height / 2
            color: root.pal.alpha(root.pal.fg, stepMouse.containsMouse ? 0.08 : 0)

            LucideIcon {
              anchors.centerIn: parent
              name: (parent.modelData < 0) !== I18n.rightToLeft ? "chevron-left" : "chevron-right"
              size: Style.space(12)
              color: root.pal.muted
            }

            MouseArea {
              id: stepMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.step(parent.modelData)
              Accessible.role: Accessible.Button
              Accessible.name: parent.modelData < 0 ? qsTr("Previous month") : qsTr("Next month")
              Accessible.onPressAction: root.step(parent.modelData)
            }
          }
        }
      }
    }

    Column {
      y: head.height + root.headGap
      width: parent.width

      // Mon … Sun, with W over the week-number column.
      Row {
        height: root.dayNamesH
        Label { width: root.cell; text: qsTr("W"); opacity: 0.55; horizontalAlignment: Text.AlignHCenter }
        Repeater {
          model: [1, 2, 3, 4, 5, 6, 7]
          Label {
            required property int modelData
            width: root.cell
            text: new Date(2024, 0, modelData).toLocaleDateString(root.locale, "ddd").charAt(0)
            horizontalAlignment: Text.AlignHCenter
          }
        }
      }

      Repeater {
        model: root.grid

        Row {
          required property var modelData
          height: root.rowH

          Label {
            width: root.cell
            height: parent.height
            text: I18n.formatNumber(parent.modelData.week)
            opacity: 0.55
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
          }

          Repeater {
            model: parent.modelData.days

            Item {
              required property var modelData
              width: root.cell
              height: root.rowH

              Rectangle {
                anchors.centerIn: parent
                width: Style.space(23)
                height: Style.space(20)
                radius: height / 2
                color: parent.modelData.today ? root.pal.crab : "transparent"
              }

              Text {
                anchors.centerIn: parent
                text: I18n.formatNumber(parent.modelData.day)
                textFormat: Text.PlainText
                color: parent.modelData.today ? root.pal.card
                  : parent.modelData.inMonth ? (parent.modelData.weekend ? root.pal.muted : root.pal.strong)
                  : root.pal.alpha(root.pal.muted, 0.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: parent.modelData.today
              }
            }
          }
        }
      }
    }

    // The wheel steps the month, a notch at a time.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.NoButton
      onWheel: function(w) { if (w.angleDelta.y !== 0) root.step(w.angleDelta.y < 0 ? 1 : -1) }
    }
  }

}

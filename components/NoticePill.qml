import QtQuick

Item {
  id: root
  property alias notice: card.notice
  property alias service: card.service
  property alias colors: card.colors
  property alias palette: card.islandPalette
  property alias animationPack: card.animationPack
  readonly property alias hovered: card.hovered
  readonly property alias hasActions: card.hasActions
  readonly property alias surface: card
  readonly property int shadowMargin: 3
  signal activated()
  signal dismissed()
  implicitHeight: card.implicitHeight + shadowMargin * 2

  Rectangle {
    x: card.x - 1
    y: card.y - 1
    width: card.width
    height: card.height
    radius: card.radius
    color: root.palette ? root.palette.shadowLight : "transparent"
  }

  Rectangle {
    x: card.x + 2
    y: card.y + 3
    width: card.width
    height: card.height
    radius: card.radius
    color: root.palette ? root.palette.shadowDark : "transparent"
  }

  NoticeCard {
    id: card
    anchors.fill: parent
    anchors.margins: root.shadowMargin
    pill: true
    onActivated: root.activated()
    onDismissed: root.dismissed()
  }
}

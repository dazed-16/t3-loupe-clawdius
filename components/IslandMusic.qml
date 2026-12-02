import QtQuick
import Quickshell.Services.Mpris
import qs.Commons

// Read-only snapshot of Spotify's local MPRIS player for the Clawd Watch island.
Item {
  id: root

  property QtObject palette
  property string animationPack: "classic"
  property bool active: true
  property bool reduceMotion: false

  readonly property var player: selectSpotify(Mpris.players ? Mpris.players.values : [])
  readonly property bool available: player !== null
  readonly property bool playing: available && player.isPlaying
  readonly property bool dancing: active && playing && !reduceMotion && !Style.reduceMotion
  readonly property string title: available ? bounded(player.trackTitle, 120) : ""
  readonly property string artist: available ? bounded(player.trackArtist, 100) : ""
  readonly property string displayTitle: title || (playing ? qsTr("Playing music") : qsTr("Spotify is paused"))
  readonly property string displayArtist: artist || "Spotify"
  readonly property int gap: Style.space(14)
  implicitHeight: Math.max(Style.space(86), content.implicitHeight + Style.space(32))

  function bounded(value, limit) {
    // MPRIS metadata is user supplied. Normalize whitespace and cap the amount
    // of text the island retains and displays.
    return String(value || "").replace(/[\x00-\x1f\x7f]/g, " ").replace(/\s+/g, " ").trim().slice(0, limit)
  }

  function selectSpotify(players) {
    var paused = null
    for (var i = 0; i < players.length; i++) {
      var candidate = players[i]
      if (!candidate || !/^org\.mpris\.MediaPlayer2\.spotify(?:[._-]|$)/i.test(String(candidate.dbusName || ""))) continue
      if (candidate.isPlaying) return candidate
      if (!paused) paused = candidate
    }
    return paused
  }

  Row {
    id: content
    anchors.centerIn: parent
    width: Math.max(0, parent.width - Style.space(32))
    spacing: root.gap

    Item {
      width: Style.space(84)
      height: Style.space(54)
      anchors.verticalCenter: parent.verticalCenter

      Clawd {
        id: crab
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        unit: Math.max(1, Math.round(Style.space(3)))
        color: root.palette ? root.palette.crab : "#D97757"
        mood: "idle"
        animationPack: root.animationPack
        animate: root.dancing
        transform: Translate { y: root.dancing ? dance.y : 0 }
      }

      SequentialAnimation {
        id: dance
        property real y: 0
        running: root.dancing
        loops: Animation.Infinite
        NumberAnimation { target: dance; property: "y"; to: -Style.space(5); duration: Style.duration(190); easing.type: Easing.OutQuad }
        NumberAnimation { target: dance; property: "y"; to: 0; duration: Style.duration(210); easing.type: Easing.OutCubic }
        PauseAnimation { duration: Style.duration(120) }
        NumberAnimation { target: dance; property: "y"; to: -Style.space(3); duration: Style.duration(150); easing.type: Easing.OutQuad }
        NumberAnimation { target: dance; property: "y"; to: 0; duration: Style.duration(180); easing.type: Easing.OutCubic }
        PauseAnimation { duration: Style.duration(300) }
      }
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(0, parent.width - Style.space(84) - content.spacing)
      spacing: Style.space(5)

      Text {
        width: parent.width
        text: root.available ? root.displayTitle : qsTr("Spotify isn’t available")
        textFormat: Text.PlainText
        color: root.palette ? root.palette.strong : "white"
        font.family: Style.font.family
        font.pixelSize: Typo.heading
        font.bold: true
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        width: parent.width
        text: root.available ? root.displayArtist : qsTr("Open Spotify to see what’s playing")
        textFormat: Text.PlainText
        color: root.palette ? root.palette.muted : "#aaaaaa"
        font.family: Style.font.family
        font.pixelSize: Typo.body
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      Text {
        visible: root.available
        text: root.playing ? qsTr("NOW PLAYING") : qsTr("PAUSED")
        textFormat: Text.PlainText
        color: root.palette ? root.palette.muted : "#aaaaaa"
        font.family: Style.font.family
        font.pixelSize: Typo.bodySmall
        font.bold: true
      }
    }
  }
}

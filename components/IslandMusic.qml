import QtQuick
import Quickshell.Services.Mpris
import qs.Commons
import "../lib/Music.js" as Music

Item {
  id: root

  property QtObject palette
  property var service: null
  property bool active: true
  property bool reduceMotion: false
  property real elapsed: 0

  readonly property var player: Music.selectMusicPlayer(Mpris.players ? Mpris.players.values : [])
  readonly property bool available: player !== null
  readonly property bool playing: available && player.isPlaying
  readonly property bool dancing: active && playing && !reduceMotion && !Style.reduceMotion
  readonly property string title: available ? Music.metadata(player.trackTitle, 120) : ""
  readonly property string artist: available ? Music.metadata(player.trackArtist, 100) : ""
  readonly property string artUrl: available && player.trackArtUrl ? String(player.trackArtUrl).slice(0, 128) : ""
  readonly property bool showArtwork: service !== null && (!service.settings || service.settings.musicArtwork !== false)
  readonly property real duration: available && player.lengthSupported ? Number(player.length) : 0
  readonly property bool showElapsed: available && player.positionSupported === true
  readonly property int gap: Style.space(14)
  readonly property bool compact: width < Style.space(445)
  implicitHeight: Math.max(Style.space(114), content.implicitHeight + Style.space(28))

  function samplePosition() {
    var current = player
    var position = current && current.positionSupported ? Number(current.position) : 0
    elapsed = Number.isFinite(position) ? Math.max(0, duration > 0 ? Math.min(position, duration) : position) : 0
  }

  function clock(seconds) {
    var whole = Math.floor(seconds)
    return Math.floor(whole / 60) + ":" + String(whole % 60).padStart(2, "0")
  }

  function requestArtwork() {
    if (active && showArtwork && /^https:\/\/i\.scdn\.co\/image\/[a-f0-9]{32,64}$/i.test(artUrl)
        && typeof service.requestArtwork === "function") service.requestArtwork(artUrl)
  }

  onArtUrlChanged: requestArtwork()
  onShowArtworkChanged: requestArtwork()
  onActiveChanged: requestArtwork()
  onPlayerChanged: samplePosition()
  onPlayingChanged: samplePosition()
  onTitleChanged: samplePosition()
  onShowElapsedChanged: samplePosition()
  Component.onCompleted: requestArtwork()

  Timer {
    interval: 1000
    repeat: true
    running: root.active && root.showElapsed
    onTriggered: root.samplePosition()
  }

  Rectangle {
    anchors.fill: parent
    radius: Style.space(18)
    color: root.palette ? root.palette.card : "#18181b"
    SoftLift { palette: root.palette; radius: parent.radius }
  }

  Column {
    id: content
    anchors.centerIn: parent
    width: Math.max(0, parent.width - Style.space(28))
    spacing: root.gap

    Row {
      width: parent.width
      spacing: root.gap

      Rectangle {
        id: cover
        width: root.compact ? Style.space(54) : Style.space(78)
        height: width
        anchors.verticalCenter: parent.verticalCenter
        radius: Style.space(8)
        color: root.palette ? root.palette.inset : "#111114"
        border.color: root.palette ? root.palette.hairline : "#444444"
        border.width: 1

        LucideIcon {
          anchors.centerIn: parent
          visible: artwork.status !== Image.Ready
          name: "music"
          size: Style.space(23)
          color: root.palette ? root.palette.muted : "#aaaaaa"
        }

        Image {
          id: artwork
          objectName: "spotifyCover"
          anchors.fill: parent
          anchors.margins: 1
          source: root.service && root.showArtwork && root.artUrl && root.artUrl === root.service.artworkKey ? root.service.artworkData : ""
          sourceSize: Qt.size(192, 192)
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          clip: true
          Accessible.name: qsTr("Album cover")
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - cover.width - root.gap)
        spacing: Style.space(5)

        Text {
          width: parent.width
          text: root.available ? root.title || Music.playerLabel(root.player) : qsTr("No music player available")
          textFormat: Text.PlainText
          color: root.palette ? root.palette.strong : "white"
          font.family: root.palette ? root.palette.uiFamily : Style.font.family
          font.pixelSize: Typo.heading
          font.bold: true
          elide: Text.ElideRight
        }

        Text {
          width: parent.width
          text: root.available ? root.artist || Music.playerLabel(root.player) : qsTr("Open Sonora or Spotify to see what’s playing")
          textFormat: Text.PlainText
          color: root.palette ? root.palette.muted : "#aaaaaa"
          font.family: root.palette ? root.palette.uiFamily : Style.font.family
          font.pixelSize: Typo.body
          elide: Text.ElideRight
        }

        Rectangle {
          visible: root.showElapsed && root.duration > 0
          width: parent.width
          height: Style.space(3)
          radius: height / 2
          color: root.palette ? root.palette.hairline : "#444444"
          Rectangle {
            width: parent.width * (root.duration > 0 ? Math.min(1, root.elapsed / root.duration) : 0)
            height: parent.height
            radius: parent.radius
            color: root.palette ? root.palette.focus : "white"
          }
        }

        Text {
          visible: root.available
          width: parent.width
          text: [root.playing ? qsTr("NOW PLAYING") : qsTr("PAUSED"),
            root.showElapsed ? root.clock(root.elapsed) + (root.duration > 0 ? " / " + root.clock(root.duration) : "") : ""]
            .filter(Boolean).join(" · ")
          textFormat: Text.PlainText
          color: root.palette ? root.palette.muted : "#aaaaaa"
          font.family: root.palette ? root.palette.uiFamily : Style.font.family
          font.pixelSize: Typo.bodySmall
          font.bold: true
          elide: Text.ElideRight
        }
      }
    }

    Rectangle {
      visible: root.available
      width: parent.width
      height: Style.space(root.compact ? 76 : 98)
      radius: Style.space(10)
      color: root.palette ? root.palette.inset : "#111114"
      border.color: root.palette ? root.palette.hairline : "#444444"
      border.width: 1
      Accessible.name: qsTr("Clawd on turntables, vinyl, guitar, and drums")

      Row {
        id: stage
        anchors.fill: parent
        anchors.margins: Style.space(8)
        spacing: Style.space(4)

        Repeater {
          model: root.available ? Music.scenes : []
          delegate: MusicClawd {
            required property var modelData
            scene: modelData.id
            width: Math.max(0, (stage.width - stage.spacing * (Music.scenes.length - 1)) / Music.scenes.length)
            height: stage.height
            animate: root.dancing
          }
        }
      }
    }
  }
}

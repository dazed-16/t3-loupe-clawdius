import QtQuick
import qs.Commons

Row {
  id: root

  property string title: ""
  property string artist: ""
  property bool animate: false
  property real labelLimit: 0
  property real markerSize: Style.space(14)
  property color ink: "white"
  property font labelFont: Qt.font({ family: "monospace", pixelSize: Style.font.bodySmall })

  readonly property string fullTitle: artist ? title + " — " + artist : title
  readonly property bool showArtist: artist !== "" && labelLimit >= Math.max(Style.space(60), divider.implicitWidth * 2.5)
  readonly property real titleWidth: Math.ceil(titleMetrics.advanceWidth)
  readonly property real artistWidth: Math.ceil(artistMetrics.advanceWidth)
  readonly property real labelWidth: Math.min(labelLimit,
    titleWidth + (showArtist ? divider.implicitWidth + artistWidth : 0))
  spacing: Style.space(6)

  TextMetrics { id: titleMetrics; font: root.labelFont; text: root.title }
  TextMetrics { id: artistMetrics; font: root.labelFont; text: root.artist }

  MusicClawd {
    scene: "dj-deck"
    width: root.markerSize
    height: width
    anchors.verticalCenter: parent.verticalCenter
    animate: root.animate
  }

  Row {
    visible: root.labelWidth > 0
    width: root.labelWidth
    anchors.verticalCenter: parent.verticalCenter

    ElidedText {
      id: track
      objectName: "tickerTrack"
      // Prefer the full title while keeping enough room for the artist to be recognizable.
      readonly property real artistReserve: Math.min(root.artistWidth, Math.max(divider.width, parent.width * 0.18))
      width: root.showArtist ? Math.min(root.titleWidth, Math.max(0, parent.width - divider.width - artistReserve)) : parent.width
      fullText: root.title
      font: root.labelFont
      color: root.ink
      renderType: Text.NativeRendering
    }

    Text {
      id: divider
      visible: root.showArtist
      text: "  —  "
      textFormat: Text.PlainText
      font: root.labelFont
      color: root.ink
      renderType: Text.NativeRendering
    }

    ElidedText {
      objectName: "tickerArtist"
      visible: root.showArtist
      width: Math.max(0, parent.width - track.width - divider.width)
      fullText: root.artist
      font: root.labelFont
      color: root.ink
      renderType: Text.NativeRendering
    }
  }
}

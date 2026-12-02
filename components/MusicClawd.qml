import QtQuick
import "../lib/Music.js" as Music

Item {
  id: root
  required property string scene
  property bool animate: false

  readonly property alias frame: gif.currentFrame
  readonly property var artwork: Music.scenes.find(function(entry) { return entry.id === root.scene })
  readonly property real fit: artwork ? Math.min(width / artwork.width, height / artwork.height) : 0
  clip: true

  AnimatedImage {
    id: gif
    objectName: "musicClawd:" + root.scene
    source: root.visible && root.artwork ? Qt.resolvedUrl("../assets/music/" + root.scene + ".gif") : ""
    x: root.artwork ? Math.round((root.width - root.artwork.width * root.fit) / 2 - root.artwork.left * root.fit) : 0
    y: root.artwork ? Math.round((root.height - root.artwork.height * root.fit) / 2 - root.artwork.top * root.fit) : 0
    width: Math.round(480 * root.fit)
    height: width
    readonly property int decodeSize: Math.min(192, Math.max(72, Math.round(root.height * 3)))
    sourceSize: Qt.size(decodeSize, decodeSize)
    smooth: false
    playing: root.animate && root.visible
    Accessible.ignored: true
  }
}

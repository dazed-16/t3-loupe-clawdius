.pragma library

// Bounds of the visible art across each loop, in source pixels. The viewport
// fits this rectangle so transparent GIF margins do not shrink the sprite.
var packs = {
  myclawd: {
    width: 192, height: 64,
    crops: {
      typing: [4, 4, 185, 57], thinking: [4, 0, 179, 57],
      idle: [4, 8, 72, 49], sleep: [4, 0, 129, 56], waiting: [4, 4, 135, 52]
    }
  },
  "clawd-400": {
    width: 480, height: 480,
    crops: {
      typing: [84, 228, 396, 240], thinking: [48, 60, 408, 372],
      idle: [96, 24, 360, 420], sleep: [60, 0, 384, 432], waiting: [60, 48, 360, 384]
    }
  }
}

function clip(pack, mood) {
  if (!Object.prototype.hasOwnProperty.call(packs, pack)) return null
  var entry = packs[pack]
  if (!Object.prototype.hasOwnProperty.call(entry.crops, mood)) return null
  var b = entry.crops[mood]
  return { file: pack + "/" + mood + ".gif", width: entry.width, height: entry.height,
    left: b[0], top: b[1], visibleWidth: b[2], visibleHeight: b[3] }
}

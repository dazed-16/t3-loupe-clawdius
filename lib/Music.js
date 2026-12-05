.pragma library

// Visible pixel bounds across all frames of each 480 × 480 GIF.
var scenes = [
  { id: "dj-deck", left: 96, top: 0, width: 312, height: 444 },
  { id: "dj-vinyl", left: 96, top: 0, width: 348, height: 444 },
  { id: "guitar", left: 108, top: 12, width: 276, height: 420 },
  { id: "drums", left: 0, top: 60, width: 480, height: 396 }
]

function metadata(value, limit) {
  return String(value || "").replace(/[\x00-\x1f\x7f]/g, " ").replace(/\s+/g, " ").trim().slice(0, limit)
}

function playerLabel(player) {
  var name = String(player && player.dbusName || "")
  if (/^org\.mpris\.MediaPlayer2\.sonora(?:[._-]|$)/i.test(name)) return "Sonora"
  if (/^org\.mpris\.MediaPlayer2\.spotify(?:[._-]|$)/i.test(name)) return "Spotify"
  return ""
}

function selectMusicPlayer(players) {
  var best = null
  var bestScore = 0
  for (var player of players) {
    var label = playerLabel(player)
    if (!label) continue
    var score = (player.isPlaying ? 2 : 0) + (label === "Sonora" ? 2 : 1)
    if (score > bestScore) {
      best = player
      bestScore = score
    }
  }
  return best
}

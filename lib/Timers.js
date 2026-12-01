.pragma library

// Timers and alarms: the sums and the words.
// A timer is {id, kind: timer | alarm, label, at (ms), len (ms)}.

var kinds = [
  { id: "timer", name: "Timer", verb: "Start", ring: "Timer" },
  { id: "alarm", name: "Alarm", verb: "Set alarm", ring: "Alarm" }
]

var presets = [5, 10, 25, 45]
function pad(n) {
  return (n < 10 ? "0" : "") + n
}

// Time left on a running thing: 4:32 under an hour, 1h 05m above.
function left(ms) {
  var s = Math.max(0, Math.ceil(ms / 1000))
  var h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60
  if (h > 0) return h + "h " + pad(m) + "m"
  return m + ":" + pad(s % 60)
}

// The value shown on the setter: minutes as "10 min" / "1h 30m".
function span(min) {
  if (min < 60) return min + " min"
  return Math.floor(min / 60) + "h" + (min % 60 ? " " + pad(min % 60) + "m" : "")
}

function clock(minOfDay) {
  var m = ((minOfDay % 1440) + 1440) % 1440
  return pad(Math.floor(m / 60)) + ":" + pad(m % 60)
}

// The next time the clock reads minOfDay, strictly after `now`.
function nextClock(minOfDay, now) {
  var d = new Date(now)
  d.setHours(Math.floor(minOfDay / 60), minOfDay % 60, 0, 0)
  if (d.getTime() <= now) d.setDate(d.getDate() + 1)
  return d.getTime()
}

// A sensible alarm to start from: the next half hour.
function defaultAlarm(now) {
  var d = new Date(now + 30 * 60000)
  return d.getHours() * 60 + (d.getMinutes() < 30 ? 0 : 30)
}

// Steps for the − / + buttons: finer when short.
function step(min, dir) {
  var by = min < 10 || (min === 10 && dir < 0) ? 1 : min < 60 || (min === 60 && dir < 0) ? 5 : 15
  return Math.max(1, Math.min(600, min + dir * by))
}

function id() {
  return Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36)
}

function ringName(kind) {
  for (var i = 0; i < kinds.length; i++) if (kinds[i].id === kind) return kinds[i].ring
  return "Timer"
}

// Validate saved timers before scheduling them. IDs are unique and the UI
// generates only countdowns and alarms.
var maxTimers = 6

function readTimers(text) {
  if (text.length > 4096) throw new Error("Invalid timer data")
  var entries = JSON.parse(text)
  if (!Array.isArray(entries)) throw new Error("Invalid timer data")
  var ids = new Set()
  return entries.slice(0, maxTimers).filter(function(entry) {
    if (!entry || typeof entry.id !== "string" || !/^[a-z0-9]{1,24}$/.test(entry.id) || ids.has(entry.id)) return false
    if (entry.kind !== "timer" && entry.kind !== "alarm") return false
    if (typeof entry.label !== "string" || entry.label.length > 64) return false
    if (!Number.isSafeInteger(entry.at) || entry.at < 0 || !Number.isSafeInteger(entry.len) || entry.len <= 0) return false
    ids.add(entry.id)
    return true
  })
}

function partition(entries, now) {
  var due = [], remaining = []
  for (var entry of entries) (entry.at <= now ? due : remaining).push(entry)
  return { due: due, remaining: remaining }
}

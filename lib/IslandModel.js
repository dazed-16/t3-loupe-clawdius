.pragma library

// T3 rows are already ordered for the main Loupe panel. Keep a live thread on
// the island while it works, unless one with a more urgent state appears.
function priority(row, now) {
  if (row.state === "input" || row.state === "plan") return 0
  if (row.state === "failed" && row.completedAt > 0 && row.completedAt <= now && now - row.completedAt < 15000) return 1
  if (isRecentFinish(row, now, 30000)) return 2
  if (row.state === "working" || row.state === "waiting" || row.state === "queued" || row.state === "background") return 3
  if (row.state === "limited") return 4
  if (row.state === "failed") return 5
  return 6
}

function isRecentFinish(row, now, duration) {
  return (row.state === "review" || row.state === "idle") && row.lastRunMs >= 8000
    && row.completedAt > 0 && now - row.completedAt >= 0 && now - row.completedAt < duration
}

function overview(rows, now, previousKey) {
  var candidates = rows.filter(function(row) { return !row.parentId && priority(row, now) < 6 })
  candidates.sort(function(a, b) { return priority(a, now) - priority(b, now) })
  var lead = candidates[0] || null
  var previous = candidates.find(function(row) { return row.key === previousKey })
  if (lead && previous && priority(previous, now) === priority(lead, now)) lead = previous
  return { lead: lead, rail: candidates.filter(function(row) { return row !== lead }) }
}

function pose(row, detail, now) {
  if (!row) return "idle"
  if (row.state === "input" || row.state === "plan") return "waiting"
  if (row.state === "failed") return "failed"
  if (row.state === "limited") return "sleep"
  if (isRecentFinish(row, now, 30000)) return "done"
  if (row.state === "queued" || row.state === "waiting") return "thinking"
  if (row.state === "working" || row.state === "background") {
    var activity = detail && detail.activity ? detail.activity : row.activity || []
    var last = activity[activity.length - 1]
    if (last && last.status === "running") return last.icon === "brain" ? "thinking" : "typing"
    if (detail && now - ((last && last.at) || row.activeSince || now) >= 8000) return "thinking"
    return "typing"
  }
  return "idle"
}

function barPose(lead, detail, now, known) {
  if (!known) return "sleep"
  if (!lead) {
    var hour = new Date(now).getHours()
    return hour < 6 ? "sleep" : "idle"
  }
  var selected = pose(lead, detail, now)
  if (selected === "done" && !isRecentFinish(lead, now, 3500)) return "idle"
  if (selected === "failed" && priority(lead, now) !== 1) return "idle"
  return selected
}

function providers(environments) {
  var items = []
  for (var machine of environments) {
    for (var provider of machine.providers || []) {
      if (provider.windows && provider.windows.some(function(w) { return typeof w.usedPercent === "number" }))
        items.push({ environment: machine, provider: provider })
    }
  }
  return items
}

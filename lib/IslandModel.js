.pragma library

function commandApprovalRows(rows) {
  return rows.filter(function(row) { return row.state === "input" && !row.stale && row.pendingKind === "command" })
}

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

function providerFamily(provider) {
  var value = String(provider.driver || provider.name || "").toLowerCase()
  if (/^codex(?:$|[ ._-])/.test(value)) return "codex"
  if (/^claude(?:agent|[ ._-]|$)/.test(value)) return "claude"
  return value
}

function defaultProviderName(provider, family) {
  var name = String(provider.name || "").trim().toLowerCase()
  return name === family || (family === "claude" && name === "claude code")
}

function sameUsageWindows(a, b) {
  if (!a.length || a.length !== b.length) return false
  function signature(window) {
    return [window.kind || "", window.label || "", window.durationMins || 0, window.usedPercent].join(":")
  }
  return a.every(function(window) {
    return Number.isFinite(window.resetsAt) && b.some(function(other) {
      return signature(window) === signature(other) && Number.isFinite(other.resetsAt)
        && Math.abs(window.resetsAt - other.resetsAt) < 60000
    })
  })
}

function providerAccounts(environments) {
  var accounts = []
  for (var environment of environments || []) {
    if (environment.state !== "live" && environment.state !== "polling") continue
    for (var provider of environment.providers || []) {
      var family = providerFamily(provider)
      var snapshot = { environment: environment, provider: provider }
      var candidates = accounts.filter(function(account) {
        if (account.family !== family) return false
        var fingerprint = provider.usageAccountKey
        if (fingerprint && account.fingerprint) return fingerprint === account.fingerprint
        if (account.sources.some(function(source) { return source.environment.id === environment.id })) return false
        var previous = account.provider
        var aliases = previous.name === provider.name || defaultProviderName(previous, family) || defaultProviderName(provider, family)
        if (!aliases) return false
        if (!(previous.windows || []).length && !(provider.windows || []).length) return previous.name === provider.name
        return sameUsageWindows(previous.windows || [], provider.windows || [])
      })
      var existing = candidates.length === 1 ? candidates[0] : null
      if (!existing) {
        accounts.push({ family: family, fingerprint: provider.usageAccountKey, environment: environment,
          provider: provider, sources: [snapshot] })
        continue
      }
      existing.sources.push(snapshot)
      existing.fingerprint = existing.fingerprint || provider.usageAccountKey
      var name = defaultProviderName(existing.provider, family) ? provider.name : existing.provider.name
      if ((provider.checkedAt || 0) > (existing.provider.checkedAt || 0)) {
        existing.provider = provider
        existing.environment = environment
      }
      if (existing.provider.name !== name) existing.provider = Object.assign({}, existing.provider, { name: name })
    }
  }
  return accounts
}

function providers(environments) {
  return providerAccounts(environments).filter(function(account) {
    return (account.provider.windows || []).some(function(window) { return typeof window.usedPercent === "number" })
  })
}

// Active child runs come from the already watched shell rows and their parents' pending-task
// projections. Never request child subscriptions just to populate this small view.
function configuredProvider(raw, envId, environments) {
  var key = String(raw || "").toLowerCase()
  if (!key) return null
  var env = (environments || []).find(function(e) { return e.id === envId })
  return env && (env.providers || []).find(function(p) {
    return String(p.id || "").toLowerCase() === key || String(p.name || "").toLowerCase() === key
  })
}

function threadProviderFamily(raw, envId, environments) {
  return providerFamily(configuredProvider(raw, envId, environments) || { name: raw })
}

function agents(rows, environments, details) {
  var active = { working: true, waiting: true, queued: true, background: true, input: true, plan: true }
  var byId = Object.create(null)
  ;(rows || []).forEach(function(row) { if (row && row.id) byId[row.envId + ":" + row.id] = row })
  var tasksByChild = Object.create(null)
  ;(rows || []).forEach(function(parent) { (parent.subagentTasks || []).forEach(function(task) {
    if (task.childThreadId) tasksByChild[parent.envId + ":" + task.childThreadId] = task
  }) })
  var liveEnvironments = Object.create(null)
  ;(environments || []).forEach(function(env) {
    if (!env.stale && (env.state === "live" || env.state === "polling")) liveEnvironments[env.id] = true
  })
  var found = Object.create(null), result = []
  function providerLabel(raw, configured, model) {
    var key = String(raw || "").toLowerCase()
    if (configured) return configured.name || configured.id
    if (/codex|openai/.test(key)) return "Codex"
    if (/claude|anthropic/.test(key)) return "Claude"
    if (/deepseek/.test(key)) return "DeepSeek"
    if (key) return raw
    var modelKey = String(model || "").toLowerCase()
    if (/deepseek/.test(modelKey)) return "DeepSeek"
    if (/claude|anthropic/.test(modelKey)) return "Claude"
    if (/codex/.test(modelKey)) return "Codex"
    return "Unknown provider"
  }
  function add(row, task, role) {
    var id = row ? row.id : task.childThreadId
    if (!row && (!task || !task.taskId && !task.childThreadId)) return
    var envId = row ? row.envId : task.envId
    if (!liveEnvironments[envId]) return
    var key = envId + ":" + (id || "task:" + task.taskId)
    if (found[key]) return
    found[key] = true
    var d = row && details ? details[row.key] : null
    var model = row && row.model || task && task.model || ""
    var rawProvider = row && row.provider || task && task.provider || ""
    var configured = configuredProvider(rawProvider, envId, environments)
    var taskTitle = task && task.title
    var title = taskTitle && taskTitle !== "Subagent task" ? taskTitle : row ? row.title : taskTitle
    var state = row && active[row.state] ? row.state : task && task.state || "working"
    var stateLabel = state === "input" ? "Needs input" : state === "plan" ? "Needs review" : state === "queued" ? "Queued"
      : state === "waiting" ? "Finishing" : state === "background" ? "Background work" : "Working"
    result.push({ envId: envId, id: id || "", key: key, openable: !!row, role: role, state: state, stateLabel: stateLabel,
      title: title || "Subagent task",
      provider: providerLabel(rawProvider, configured, model),
      providerFamily: providerFamily(configured || { name: rawProvider }),
      model: model, tool: row && row.currentTool !== undefined ? row.currentTool : d && d.currentTool || "" })
  }
  ;(rows || []).forEach(function(row) {
    if (row && (row.parentId || row.subagent) && active[row.state])
      add(row, tasksByChild[row.envId + ":" + row.id] || null, "subagent")
  })
  for (var parent of rows || []) {
    // Some provider-native children exist only on the parent's live thread feed.
    for (var subagent of parent.watchedSubagents || []) {
      var child = byId[parent.envId + ":" + subagent.childThreadId] || null
      add(child, { envId: parent.envId, taskId: subagent.id, childThreadId: subagent.childThreadId,
        title: subagent.title, provider: subagent.provider, model: subagent.model,
        state: subagent.status === "pending" ? "queued" : subagent.status === "waiting" ? "waiting" : "working" }, "subagent")
    }
    for (var task of parent.subagentTasks || []) {
      var linked = byId[parent.envId + ":" + task.childThreadId] || null
      add(linked, { envId: parent.envId, taskId: task.taskId, childThreadId: task.childThreadId,
        title: task.title, provider: task.provider, model: task.model }, "subagent")
    }
  }
  for (var row of rows || []) {
    if (!row.parentId && !row.subagent && active[row.state]) add(row, null, "session")
  }
  return result.slice(0, 24)
}

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import "components"
import "lib/Pets.js" as Pets
import "lib/IslandModel.js" as Island

// Shared service: owns the t3-loupe process, the theme palette and notifications.
// Bar widgets (one per monitor, in any bar or the Notch Strip) read from here.
Item {
  id: root

  readonly property string pluginDir: decodeURIComponent(Qt.resolvedUrl(".").toString().replace(/^file:\/\//, "")).replace(/\/$/, "")
  readonly property string configDir: Quickshell.env("T3_LOUPE_CONFIG_DIR") || Quickshell.env("HOME") + "/.config/t3-loupe"

  // Latest daemon state (protocol v1).
  property var environments: []
  property var rows: []
  property var counts: ({ active: 0, busy: 0, attention: 0, input: 0, review: 0 })
  property bool known: false
  property string configError: ""
  // starting | ready | stale | down
  property string health: "starting"
  property string lastError: ""
  property double lastReceived: 0

  // Thread detail pushed while a drawer is open: key "env:thread" → detail.
  property var details: ({})
  property int openPanels: 0
  property int openPreviews: 0
  property double now: Date.now()
  readonly property double lastCrabEvent: rows.reduce(function(last, row) {
    var show = !row.parentId && (row.state === "failed"
      || ((row.state === "idle" || row.state === "review") && row.lastRunMs >= 8000))
    return show ? Math.max(last, row.completedAt || 0) : last
  }, 0)
  onRowsChanged: now = Date.now()

  property var settings: ({})
  property var approvals: ({})
  property var retries: ({})
  property string artworkKey: ""
  property string artworkData: ""
  property double artworkRequestedAt: 0
  property string petInstallState: ""
  property string petInstallError: ""
  property string petInstallLink: ""
  signal petLinkPasted(string link)
  property bool scanPets: true
  readonly property var petFiles: {
    var files = []
    for (var i = 0; i < petFolder.count; i++) {
      var id = petFolder.get(i, "fileBaseName")
      if (Pets.validId(id)) files.push({ id: id, url: petFolder.get(i, "fileUrl") })
    }
    return files
  }
  readonly property var selectedPets: Pets.selected(settings.agentPets, petFiles)
  readonly property var providerPets: settings.providerPets || ({})

  function setProviderPet(provider, choice) {
    if (provider !== "codex" && provider !== "claude") return
    if (choice !== "auto" && Pets.providerChoice(provider, { [provider]: choice }, petFiles) === "auto") return
    var next = Object.assign({}, providerPets)
    next[provider] = choice
    setSetting("providerPets", next)
  }

  function threadPet(row) {
    if (!row) return ""
    var family = Island.threadProviderFamily(row.provider, row.envId, environments)
    return Pets.atlasFor("", [], petFiles, family, providerPets)
  }

  function noticePet(notice) {
    if (!notice) return ""
    return threadPet(notice.provider ? notice : rowByKey(notice.key))
  }

  // Panel text size: a pixel bump over the shell's type scale, saved as settings.json "textSize".
  // The footer control and +/- step through four presets; the default is the smallest.
  readonly property var textSizes: [0, 2, 4, 6]
  readonly property real savedTextSize: settings && typeof settings.textSize === "number" ? Math.max(-2, Math.min(8, settings.textSize)) : 0
  property real pendingTextSize: NaN   // shown immediately, until the settings file reloads
  readonly property real textSize: !isNaN(pendingTextSize) ? pendingTextSize : savedTextSize
  // Index of the largest preset at or below the current size.
  readonly property int textSizeStep: {
    var step = 0
    for (var i = 0; i < textSizes.length; i++) if (textSize >= textSizes[i]) step = i
    return step
  }
  onTextSizeChanged: Typo.bump = textSize
  Component.onCompleted: Typo.bump = textSize

  function setTextSize(value) {
    pendingTextSize = value
    setSetting("textSize", value)
  }
  function setSetting(key, value) {
    var next = {}
    for (var k in settings) next[k] = settings[k]
    next[key] = value
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
    settings = next
  }
  function toggleAgentPet(id) {
    var next = selectedPets.slice()
    var index = next.indexOf(id)
    if (index === -1) next.push(id)
    else next.splice(index, 1)
    setSetting("agentPets", next)
  }
  function downloadPet(id) {
    if (id !== "merle-border-collie" || petInstaller.running) return
    startPetInstall("")
  }
  function installPetLink(value) {
    var link = String(value || "").trim()
    if (!link || link.length > 2048 || /[\r\n]/.test(link) || petInstaller.running) return
    startPetInstall(link)
  }
  function startPetInstall(link) {
    petInstallLink = link
    petInstallError = ""
    petInstallState = "loading"
    petInstaller.running = true
  }
  function pastePetLink() {
    if (!petClipboard.running) petClipboard.running = true
  }
  function stepTextSize(delta) {
    var step = textSizeStep
    // An off-preset size (e.g. 1) steps up to the next preset, not past it.
    if (delta > 0 && textSize !== textSizes[step]) step -= 1
    var target = Math.max(0, Math.min(textSizes.length - 1, step + delta))
    if (textSizes[target] !== textSize) setTextSize(textSizes[target])
  }
  readonly property var theme: themeObject
  readonly property var widgets: []

  signal focusRequested(string key)
  // How the last copy ended: true once the text is on the clipboard.
  signal copied(bool ok)

  Theme { id: themeObject }
  Notifier { id: notifier; service: root }
  // Keep elapsed-time labels fresh while a panel is open or a run is active.
  Timer {
    interval: 1000
    repeat: true
    running: root.openPanels > 0 || root.openPreviews > 0 || root.counts.busy > 0
      || root.now - root.lastCrabEvent < 30000
    triggeredOnStart: true
    onTriggered: root.now = Date.now()
  }

  // The bar ring has no timers; stale detection is coarse.
  Timer {
    interval: 15000
    repeat: true
    running: true
    onTriggered: {
      if (root.health === "ready" && Date.now() - root.lastReceived > 75000) root.health = "stale"
    }
  }

  function consume(line) {
    if (line.length > 4 * 1024 * 1024) return
    var msg
    try { msg = JSON.parse(line) } catch (e) { return }
    if (!msg || msg.v !== 1) return
    lastReceived = Date.now()
    if (msg.type === "state") {
      environments = Array.isArray(msg.environments) ? msg.environments : []
      rows = Array.isArray(msg.rows) ? msg.rows : []
      counts = msg.counts || counts
      known = msg.known === true
      configError = msg.configError || ""
      health = "ready"
    } else if (msg.type === "notice") {
      notifier.notice(msg)
    } else if (msg.type === "copied") {
      copied(msg.ok === true)
    } else if (msg.type === "commandApproval") {
      var key = approvalKey(msg.envId, msg.threadId, msg.requestId)
      if (approvals[key] && approvals[key].state === "sending")
        putApproval(key, msg.ok === true ? "sent" : "error")
    } else if (msg.type === "retryRun") {
      var retry = retries[msg.envId + ":" + msg.threadId]
      if (retry && retry.runId === msg.runId && retry.state === "sending") putRetry(msg.envId + ":" + msg.threadId, msg.runId, msg.ok === true ? "sent" : "error")
    } else if (msg.type === "spotifyArtwork" && msg.url === artworkKey) {
      artworkData = typeof msg.data === "string" ? msg.data : ""
    } else if (msg.type === "detail") {
      var next = {}
      for (var k in details) next[k] = details[k]
      next[msg.envId + ":" + msg.threadId] = msg.detail
      details = next
    }
  }

  function send(obj) {
    if (!daemon.running) return false
    daemon.write(JSON.stringify(obj) + "\n")
    return true
  }

  function requestDetail(envId, threadId) { send({ cmd: "detail", envId: envId, threadId: threadId }) }
  function refresh() { send({ cmd: "refresh" }) }

  function approvalKey(envId, threadId, requestId) { return JSON.stringify([envId, threadId, requestId]) }
  function putApproval(key, state) {
    var next = {}
    var keys = Object.keys(approvals).filter(function(k) { return k !== key })
    for (var k of keys.slice(-31)) next[k] = approvals[k]
    next[key] = { state: state, at: Date.now() }
    approvals = next
  }
  function approvalState(row, requestId) {
    var result = approvals[approvalKey(row.envId, row.id, requestId)]
    if (!result) return ""
    if (result.state === "sending" && now - result.at > 18000) return "error"
    if (result.state === "sent" && now - result.at > 20000) return "error"
    return result.state
  }
  function respondToCommand(row, requestId, decision, reviewedCommand) {
    var state = approvalState(row, requestId)
    if (state === "sending" || state === "sent") return
    var sent = send({ cmd: "commandApproval", envId: row.envId, threadId: row.id,
      requestId: requestId, decision: decision, reviewedCommand: reviewedCommand })
    putApproval(approvalKey(row.envId, row.id, requestId), sent ? "sending" : "error")
  }
  // Retrying a failed thread: "" (not offered: not failed, a provider's own subagent, or no operate access),
  // "ready", "sending", "sent" or "error". Keyed by run, so a retry that fails again offers a new one.
  function putRetry(key, runId, state) {
    var next = {}
    var keys = Object.keys(retries).filter(function(k) { return k !== key })
    for (var k of keys.slice(-31)) next[k] = retries[k]
    next[key] = { runId: runId, state: state, at: Date.now() }
    retries = next
  }
  function retryState(row) {
    if (!row || row.state !== "failed" || row.nativeSubagent || !row.runId) return ""
    var env = environment(row.envId)
    if (!env || env.canApproveCommands !== true) return ""
    var result = retries[row.envId + ":" + row.id]
    if (!result || result.runId !== row.runId) return "ready"
    if (result.state === "sending" && now - result.at > 18000) return "error"
    return result.state
  }
  function retryRun(row) {
    var state = retryState(row)
    if (state !== "ready" && state !== "error") return
    var sent = send({ cmd: "retryRun", envId: row.envId, threadId: row.id, runId: row.runId })
    putRetry(row.envId + ":" + row.id, row.runId, sent ? "sending" : "error")
  }
  function requestArtwork(url) {
    if (!url || !/^https:\/\/i\.scdn\.co\/image\/[a-f0-9]{32,64}$/i.test(url)) return
    if (url === artworkKey && (artworkData || Date.now() - artworkRequestedAt < 10000)) return
    if (send({ cmd: "spotifyArtwork", url: url })) {
      artworkKey = url
      artworkRequestedAt = Date.now()
      artworkData = ""
    }
  }

  function rowByKey(key) {
    for (var i = 0; i < rows.length; i++) if (rows[i].key === key) return rows[i]
    return null
  }

  function environment(id) {
    for (var i = 0; i < environments.length; i++) if (environments[i].id === id) return environments[i]
    return null
  }

  // Bar widgets register so a notification click can open the right one.
  function registerWidget(w) { if (widgets.indexOf(w) < 0) widgets.push(w) }
  function unregisterWidget(w) { var i = widgets.indexOf(w); if (i >= 0) widgets.splice(i, 1) }

  function openOnFocusedMonitor(key) {
    var target = widgetOnFocusedMonitor()
    if (target) target.openAt(key || "")
    return target !== null
  }

  function activateNotice(key) {
    var target = widgetOnFocusedMonitor()
    if (!target || typeof target.activateNoticeKey !== "function") return false
    target.activateNoticeKey(key || "")
    return true
  }

  function widgetOnFocusedMonitor() {
    return widgetOnMonitor(Hyprland.focusedMonitor ? String(Hyprland.focusedMonitor.name) : "")
  }

  function widgetOnMonitor(monitor) {
    var target = null
    for (var i = 0; i < widgets.length; i++) {
      var w = widgets[i]
      if (!w || typeof w.openAt !== "function") continue
      if (!target) target = w
      if (monitor && w.screenName === monitor) { target = w; break }
    }
    return target
  }

  function openKeyboardView(view, monitor) {
    if (["home", "attention", "threads", "agents", "music", "usage"].indexOf(view) < 0) return "unknown view"
    var target = monitor ? widgetOnMonitor(monitor) : widgetOnFocusedMonitor()
    if (!target) return "no widget"
    target.openKeyboardView(view)
    return "ok"
  }

  readonly property string nodeBinary: typeof settings.node === "string" && settings.node ? settings.node : "node"
  readonly property string feedMode: settings.demo === true ? "demo" : settings.demo === "offline" ? "offline" : "run"
  readonly property var nodeCommand: [nodeBinary, "--disable-warning=ExperimentalWarning", pluginDir + "/daemon/main.ts"]
    .concat(feedMode === "offline" ? ["demo", "offline"] : [feedMode])
  // Settings can switch node binary or demo mode: restart the collector with the new command.
  onNodeCommandChanged: if (daemon.running) { root.details = ({}); daemon.running = false; restart.interval = 300; restart.restart() }

  Process {
    id: daemon
    command: root.nodeCommand
    running: true
    stdinEnabled: true
    stdout: SplitParser { onRead: function(line) { root.consume(line) } }
    stderr: SplitParser { onRead: function(line) { if (line.trim()) root.lastError = line.slice(0, 300) } }
    onExited: function(code) {
      if (restart.running) return
      root.health = "down"
      restart.interval = Math.min(60000, restart.interval * 2)
      restart.restart()
    }
    onStarted: restart.interval = 2500
  }

  Timer { id: restart; interval: 2500; onTriggered: daemon.running = true }

  FolderListModel {
    id: petFolder
    folder: root.scanPets ? Util.fileUrl(root.configDir + "/pets") : ""
    nameFilters: ["*.png"]
    showDirs: false
  }

  Process {
    id: petInstaller
    command: [root.pluginDir + "/bin/install-pet", root.petInstallLink ? "link" : "merle-border-collie"]
    stdinEnabled: true
    onStarted: if (root.petInstallLink) write(root.petInstallLink + "\n")
    stderr: SplitParser { onRead: function(line) { root.petInstallError = line.trim().slice(0, 160) } }
    onExited: function(code) {
      root.petInstallState = code === 0 ? "ready" : "error"
      if (code === 0) {
        root.scanPets = false
        Qt.callLater(function() { root.scanPets = true })
      }
    }
  }

  Process {
    id: petClipboard
    command: ["/bin/sh", "-c", "wl-paste --no-newline --type text 2>/dev/null | head -c 2049"]
    stdout: StdioCollector {
      onStreamFinished: {
        var link = text.trim()
        if (link.length <= 2048 && /^https:\/\/github\.com\/[^\s?#@]+$/.test(link))
          root.petLinkPasted(link)
      }
    }
  }

  FileView {
    id: settingsFile
    path: root.configDir + "/settings.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      try { root.settings = JSON.parse(text()) || {} } catch (e) { root.settings = {} }
      root.pendingTextSize = NaN
    }
    onLoadFailed: root.settings = ({})
  }

  IpcHandler {
    target: "dazed-16.t3-loupe-clawdius"
    function status(): string {
      return JSON.stringify({ health: root.health, known: root.known, counts: root.counts,
        environments: root.environments.map(function(e) {
          return { label: e.label, state: e.state, providers: e.providers.length, commandApprovals: e.canApproveCommands === true }
        }),
        lastError: root.lastError })
    }
    function barStatus(): string {
      return JSON.stringify(root.widgets.map(function(widget) { return widget.barState }))
    }
    function island(): string {
      var target = root.widgetOnFocusedMonitor()
      if (!target) return "no widget"
      if (!target.crabDisplay) return "crab display is off"
      target.toggleIsland()
      return "ok"
    }
    function keyboard(view: string): string {
      return root.openKeyboardView(view, "")
    }
    function keyboardOnScreen(view: string, monitor: string): string { return root.openKeyboardView(view, monitor) }
    function launchT3(): string {
      var target = root.widgetOnFocusedMonitor()
      if (!target) return "no widget"
      target.launchT3()
      return "ok"
    }
    function refresh(): string { root.refresh(); return "ok" }
    function toggleThreads(): string {
      var target = root.widgetOnFocusedMonitor()
      if (!target) return "no widget"
      if (target.opened) target.close()
      else target.openAt("")
      return "ok"
    }
    function open(): string { return root.openOnFocusedMonitor("") ? "ok" : "no widget" }
    function focus(key: string): string { return root.openOnFocusedMonitor(key) ? "ok" : "no widget" }
    function notice(key: string): string { return root.activateNotice(key) ? "ok" : "no widget" }
    function reviewApproval(key: string): string {
      var target = root.widgetOnFocusedMonitor()
      if (!target) return "no widget"
      target.reviewApproval(key)
      return "ok"
    }
    function testNotification(): string { notifier.test(); return "ok" }
  }
}

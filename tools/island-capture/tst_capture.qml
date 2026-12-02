import QtQuick
import QtTest
import "../../components"

TestCase {
  id: tc
  name: "IslandCapture"
  when: windowShown
  visible: true
  width: 1000
  height: 430

  readonly property color barColor: "#070703"
  readonly property color accent: "#d5e86d"
  property var request: ({ id: "cmd-1", kind: "command", prompt: "npm run migrate -- --safe-mode", commandDecisions: ["accept", "decline"] })
  property var thread: ({ key: "local:thread-1", envId: "local", id: "thread-1", title: "Refine the island soft UI", project: "ai-hub", branch: "feat/soft-ui", model: "GPT-6.2 Codex", provider: "codex", state: "working", rawStatus: "running", pendingKind: "", activity: [], subagentTasks: [], stale: false })
  property var child: ({ key: "local:agent-1", envId: "local", id: "agent-1", parentId: "thread-1", title: "Review contrast", project: "ai-hub", model: "GPT-6.2 Codex", provider: "codex", state: "working", rawStatus: "running", activity: [], stale: false })

  readonly property QtObject softPalette: IslandPalette { fg: "#bdbfad"; bg: "#070703"; accentColor: accent; barColor: barColor }
  readonly property QtObject fakeService: QtObject {
    property var rows: [tc.thread, tc.child]
    property var environments: [{ id: "local", label: "This Mac", state: "live", stale: false, sessionExpiresAt: Date.now() + 86400000,
      canApproveCommands: true, providers: [{ id: "codex", name: "Codex", windows: [{ label: "Session", usedPercent: 42, durationMins: 300, resetsAt: Date.now() + 3600000 }] }] }]
    property var details: ({ "local:thread-1": { activity: [], pending: [tc.request] } })
    property var petFiles: []
    property var selectedPets: []
    property bool known: true
    property double now: Date.now()
    property string petInstallState: ""
    readonly property var theme: ({ popup: ({ text: "#bdbfad", textDim: "#969987", accent: "#d5e86d", ask: "#d5e86d" }) })
    function environment(id) { return environments.find(function(env) { return env.id === id }) || null }
    function requestDetail() {}
    function approvalState() { return "" }
    function respondToCommand() {}
    function toggleAgentPet() {}
  }

  Rectangle { anchors.fill: parent; color: barColor }
  Rectangle { width: parent.width; height: 44; color: barColor; antialiasing: false }
  IslandSurface {
    x: 40; y: 44; width: 920; height: 350
    edge: "top"; barBackground: tc.barColor; tint: softPalette.island; rim: softPalette.rim; highlight: softPalette.shadowLight
    darkFalloff: softPalette.mix(softPalette.island, softPalette.shadowDark, 0.22)
    shoulderRadius: 12; cornerRadius: 22
  }
  IslandPanel {
    id: island
    x: 52; y: 52; width: 896; height: implicitHeight
    palette: softPalette
    service: fakeService
    overview: ({ lead: tc.thread, rail: [tc.child] })
    active: true
    pinned: true
    reduceMotion: true
    animationPack: "classic"
  }

  function save(path) {
    var done = false, ok = false
    var accepted = tc.grabToImage(function(result) { ok = result.saveToFile(path); done = true })
    verify(accepted, "grabToImage rejected " + path)
    tryVerify(function() { return done }, 5000)
    verify(ok, "could not save " + path)
  }

  function test_captureSoftViews() {
    island.view = "home"
    island.notice = null
    island.approvalOnly = false
    tryVerify(function() { return island.width > 0 && island.height > 100 })
    save("/home/daz/aihub-plans/screenshots/loupe-island/soft-home.png")

    island.notice = { kind: "needs_input", severity: "attention", title: "Approval needed", body: "Review the workspace migration before it runs." }
    save("/home/daz/aihub-plans/screenshots/loupe-island/soft-notice.png")

    island.notice = null
    island.approvalOnly = true
    island.approvalKey = "local:thread-1"
    tc.thread = Object.assign({}, tc.thread, { state: "input", rawStatus: "running", pendingKind: "command" })
    tryVerify(function() { return island.height > 100 })
    save("/home/daz/aihub-plans/screenshots/loupe-island/soft-approval.png")

    island.approvalOnly = false
    island.view = "agents"
    save("/home/daz/aihub-plans/screenshots/loupe-island/soft-agents.png")
  }
}

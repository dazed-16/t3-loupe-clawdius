import QtQuick
import QtTest
import "../../components"
import "../../lib/IslandPlacement.js" as Placement
import "../../lib/IslandModel.js" as Island
import "../../lib/Pets.js" as Pets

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

  property var claude: Object.assign({}, child, { key: "local:agent-2", id: "agent-2",
    title: "Check the workspace migration", provider: "claudeAgent", model: "Claude Opus" })

  readonly property QtObject softPalette: IslandPalette { fg: "#bdbfad"; bg: "#070703"; accentColor: accent; barColor: barColor }
  readonly property QtObject fakeService: QtObject {
    property var rows: [tc.thread, tc.child, tc.claude]
    property var environments: [{ id: "local", label: "This Mac", state: "live", stale: false, sessionExpiresAt: Date.now() + 86400000,
      canApproveCommands: true, providers: [{ id: "codex", name: "Codex", windows: [{ label: "Session", usedPercent: 42, durationMins: 300, resetsAt: Date.now() + 3600000 }] }] }]
    property var details: ({ "local:thread-1": { activity: [], pending: [tc.request] } })
    property var petFiles: [{ id: "collie", url: Qt.resolvedUrl("collie.png") }]
    property var selectedPets: []
    property var providerPets: ({ codex: "collie", claude: "clawd" })
    function threadPet(row) {
      if (!row) return ""
      return Pets.atlasFor(row.key, [], petFiles, Island.threadProviderFamily(row.provider, row.envId, environments), providerPets)
    }
    function noticePet(notice) { return notice ? threadPet(notice) : "" }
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

  Rectangle { anchors.fill: parent; color: "#171810" }
  Rectangle {
    id: bar
    width: parent.width
    height: 44
    color: barColor
    Text {
      anchors.centerIn: parent
      text: "Clawd Watch"
      textFormat: Text.PlainText
      color: softPalette.muted
      font.pixelSize: 13
    }
  }

  NoticePill {
    id: pill
    visible: false
    width: 400
    height: implicitHeight
    readonly property var position: Placement.noticeRect("top", tc.width, tc.height, width, height, bar.height, shadowMargin)
    x: position.x
    y: position.y
    palette: softPalette
    colors: fakeService.theme.popup
    service: fakeService
  }
  IslandSurface {
    visible: !pill.visible
    x: 40; y: 44; width: 920; height: 350
    edge: "top"; barBackground: tc.barColor; tint: softPalette.island; rim: softPalette.rim; highlight: softPalette.shadowLight
    darkFalloff: softPalette.mix(softPalette.island, softPalette.shadowDark, 0.22)
    shoulderRadius: 12; cornerRadius: 22
  }
  IslandPanel {
    id: island
    visible: !pill.visible
    x: 52; y: 52; width: 896; height: implicitHeight
    palette: softPalette
    service: fakeService
    overview: ({ lead: tc.thread, rail: [tc.child] })
    active: true
    pinned: true
    reduceMotion: true
    animationPack: "classic"
  }

  SignalSpy { id: activation; target: pill; signalName: "activated" }
  SignalSpy { id: dismissal; target: pill; signalName: "dismissed" }

  function save(path) {
    var done = false, ok = false
    var accepted = tc.grabToImage(function(result) { ok = result.saveToFile(path); done = true })
    verify(accepted, "grabToImage rejected " + path)
    tryVerify(function() { return done }, 5000)
    verify(ok, "could not save " + path)
  }

  function test_captureFloatingPill() {
    pill.visible = true
    compare(pill.y + pill.surface.y - bar.height, 9)
    compare(pill.surface.radius, pill.surface.height / 2)
    pill.notice = { kind: "run_completed", severity: "milestone", title: "Run completed",
      body: "Workspace migration · This Mac", envId: "local", provider: "codex" }
    save("/home/daz/aihub-plans/screenshots/loupe-island/pill-notice.png")
    pill.notice = { kind: "needs_input", severity: "attention", title: "Approval needed",
      body: "Review the workspace migration before it runs.", envId: "local", provider: "claudeAgent" }
    save("/home/daz/aihub-plans/screenshots/loupe-island/pill-approval.png")
    activation.clear()
    dismissal.clear()
    pill.surface.focusAction()
    keyClick(Qt.Key_Return)
    compare(activation.count, 1)
    keyClick(Qt.Key_Tab)
    keyClick(Qt.Key_Return)
    compare(dismissal.count, 1)
    pill.visible = false
  }

  function test_keyboardIslandOpensNotice() {
    island.keyboardMode = true
    island.notice = { kind: "run_completed", severity: "milestone", title: "Run completed", body: "" }
    island.forceActiveFocus()
    keyClick(Qt.Key_Tab)
    verify(island.noticeFocused)
    var activation = createTemporaryObject(keyboardSpy, tc)
    keyClick(Qt.Key_Return)
    compare(activation.count, 1)
    island.notice = null
    island.forceActiveFocus()
    island.keyboardMode = false
  }

  Component {
    id: keyboardSpy
    SignalSpy { target: island; signalName: "noticeActivated" }
  }

  function test_captureProviderPets() {
    island.view = "agents"
    tryCompare(island, "view", "agents")
    save("/home/daz/aihub-plans/screenshots/loupe-island/agents-provider-pets.png")
  }
}

import QtQuick
import qs.Commons
import "lib/Notices.js" as Notices

// Desktop notifications for daemon notices. Preferences live in
// ~/.config/t3-loupe/settings.json under "notifications" (see README).
// Notification text can be read by other local accounts on Omarchy (lib/Notices.js explains
// why), so by default it names only the kind of event; the click opens the thread.
QtObject {
  id: root
  property var service: null

  readonly property var glyphs: ({ attention: "󰂞", milestone: "󰄬", info: "󰌘" })

  // Text is untrusted (thread titles, when details are on); keep it from looking like an option.
  function safe(text, limit) {
    var t = String(text || "").replace(/[\r\t]/g, " ").slice(0, limit)
    return /^-/.test(t) ? "‐" + t.slice(1) : t
  }

  function notice(n) {
    var settings = service ? service.settings : null
    if (!Notices.wanted(n, settings, service ? service.openPanels : 0)) return
    var shown = Notices.text(n, settings)
    var key = n.envId && n.threadId ? n.envId + ":" + n.threadId : ""
    deliver(n.kind, n.severity, key, shown.title, shown.body)
  }

  function timersElapsed(entries) {
    var title = entries.length > 1 ? qsTr("Timers finished")
      : entries[0].kind === "alarm" ? qsTr("Alarm") : qsTr("Timer finished")
    deliver("timer_elapsed", "attention", "", title, entries.map(function(entry) { return entry.label }).join(" · "))
  }

  function deliver(kind, severity, key, title, details) {
    var target = service ? service.widgetOnFocusedMonitor() : null
    if (target && target.showNotice({
      kind: kind, severity: severity, key: key,
      title: title.replace(/\s+/g, " ").slice(0, 160),
      body: details.replace(/\s+/g, " ").slice(0, 400)
    })) return

    var argv = ["omarchy-notification-send", "--app-name", "T3 Loupe",
      "-u", severity === "attention" ? "normal" : "low",
      "-g", glyphs[severity] || glyphs.info,
      safe(title, 160)]
    var body = safe(details, 400)
    if (body) argv.push(body)
    // The click carries only opaque ids.
    if (key) argv.push("--exec", "omarchy-shell", "-q", "dazed-16.t3-loupe-clawdius", "focus", key)
    else argv.push("--exec", "omarchy-shell", "-q", "dazed-16.t3-loupe-clawdius", kind === "timer_elapsed" ? "timers" : "open")
    Util.execArgv(argv)
  }

  function test() {
    notice({ kind: "test", severity: "attention", envId: "", threadId: "", title: "T3 Loupe notifications are on", body: "Click to open the panel." })
  }
}

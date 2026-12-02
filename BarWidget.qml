import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Omarchy
import qs.Ui
import "components"
import "lib/IslandModel.js" as Island
import "lib/Music.js" as Music
import "lib/Notices.js" as Notices
import "lib/Palette.js" as Palette
import "lib/Store.js" as Store

// Bar entry: activity ring or animated crab that opens the threads panel.
// Works in any bar section and in the custom Notch Strip.
Panel {
  id: root
  moduleName: "dazed-16.t3-loupe-clawdius"
  manageIpc: false

  readonly property var service: bar && bar.shell && typeof bar.shell.serviceFor === "function" ? bar.shell.serviceFor(moduleName) : null
  readonly property var theme: service ? service.theme : null
  readonly property var counts: service ? service.counts : ({ active: 0, busy: 0, attention: 0, input: 0, review: 0 })
  readonly property bool known: service ? service.known : false
  readonly property bool paired: service ? service.environments.length > 0 : false
  // The panel's own tally, so the ring shows the same number as the Active tab.
  readonly property var tally: service ? Store.tally(service.rows) : ({ needs: 0, working: 0, active: 0 })

  // Widget settings (omarchy bar set dazed-16.t3-loupe-clawdius <key> <value>)
  readonly property string display: String(setting("display", "crab"))  // label | ring | ring-count | crab
  readonly property bool crabDisplay: display === "crab"
  readonly property bool commandApprovalPending: !!service && Island.commandApprovalRows(service.rows).length > 0
  readonly property string animationPack: String(setting("animationPack", "classic"))
  readonly property string barCompanions: String(setting("barCompanions", "off"))
  readonly property var spotify: barCompanions !== "off" && Mpris.players ? Music.selectSpotify(Mpris.players.values) : null
  readonly property bool spotifyPlaying: !!(spotify && spotify.isPlaying)
  readonly property string spotifyTitle: spotify ? Music.metadata(spotify.trackTitle, 120) : ""
  readonly property string spotifyArtist: spotify ? Music.metadata(spotify.trackArtist, 100) : ""
  readonly property bool showMusicTicker: spotifyTitle !== "" && (barCompanions === "always" || (barCompanions === "playing" && spotifyPlaying))
  readonly property bool vertical: bar ? bar.vertical : false
  readonly property string launcherPath: (service ? service.pluginDir
    : decodeURIComponent(Qt.resolvedUrl(".").toString().replace(/^(file|qs):\/\//, "")).replace(/\/$/, "")) + "/bin/focus-t3"
  readonly property string quickChatPath: (service ? service.pluginDir
    : decodeURIComponent(Qt.resolvedUrl(".").toString().replace(/^(file|qs):\/\//, "")).replace(/\/$/, "")) + "/bin/quick-chat"
  readonly property bool reduceMotion: setting("reduceMotion", false) === true
  readonly property int panelWidth: Number(setting("panelWidth", 540)) || 540

  // "centered" (floating two-pane window, default) or "dropdown" (compact panel under the bar).
  // Widget setting or settings.json "presentation"; `f` in the panel flips it for the session.
  property string presentationOverride: ""
  readonly property string presentation: presentationOverride
    || (service && service.settings && typeof service.settings.presentation === "string" ? service.settings.presentation : "")
    || String(setting("presentation", "centered"))
  readonly property bool centered: presentation === "centered"
  readonly property var content: centered
    ? (centeredLoader.item ? centeredLoader.item.panelContent : null)
    : (dropdownLoader.item ? dropdownLoader.item.panelContent : null)

  function toggleLayout() {
    presentationOverride = centered ? "dropdown" : "centered"
  }

  readonly property var screenObj: {
    var w = QsWindow.window
    return w ? w.screen : null
  }
  readonly property string screenName: screenObj ? String(screenObj.name) : ""
  readonly property var barWindow: QsWindow.window
  readonly property bool animateCrab: !reduceMotion && !Style.reduceMotion
  readonly property var meteredProviders: service ? Island.providers(service.environments) : []
  readonly property bool sweating: meteredProviders.some(function(entry) {
    return entry.provider.windows.some(function(window) {
      return window.usedPercent >= 90 && window.usedPercent < 100 && window.durationMins > 0 && window.durationMins <= 360
    })
  })
  property string previousThread: ""
  readonly property var islandOverview: Island.overview(crabDisplay && service ? service.rows : [],
    service ? service.now : 0, previousThread)
  onIslandOverviewChanged: Qt.callLater(rememberThread)
  function rememberThread() {
    var key = islandOverview.lead ? islandOverview.lead.key : ""
    if (key !== previousThread) previousThread = key
  }

  property bool keyboardWindowCreated: false
  property string keyboardView: ""
  property string pendingFocus: ""
  property var currentNotice: null
  property string islandApprovalKey: ""
  property bool hoverOpen: false
  property bool islandPinned: false
  readonly property bool islandOpen: hoverOpen || islandPinned
  readonly property bool canHoverOpen: crabDisplay && visible && !opened && !keyboardView && !islandPinned && !!bar && !!screenObj
  readonly property bool popupHovered: islandPopup.open && islandPopup.containsMouse
  readonly property bool ownsPopout: !opened && !keyboardView && (islandOpen || !!currentNotice)
  onOwnsPopoutChanged: {
    if (!bar) return
    if (ownsPopout) bar.requestPopout(noticeOwner)
    else bar.releasePopout(noticeOwner)
  }
  readonly property bool pointerOverTrigger: button.tooltipHovered
    || (clockZone.overClock && !launcher.tooltipHovered && !spotifyButton.tooltipHovered)

  IslandPalette {
    id: clawPalette
    fg: root.ink
    bg: root.theme ? root.theme.bar.background : Omarchy.Color.background
    accentColor: Omarchy.Color.accent
    barColor: root.bar ? root.bar.background : "transparent"
  }

  // Called by the service for notification clicks / IPC.
  function openAt(key) {
    keyboardView = ""
    dismissNotice()
    closeIsland()
    if (!opened) {
      pendingFocus = key
      open()
    } else if (key && content) {
      content.focusKey(key)
    }
  }

  function showNotice(notice) {
    if (!crabDisplay || !visible || !bar || !screenObj) return false
    if (keyboardView) return false
    if (!opened && bar.activePopout && bar.activePopout !== noticeOwner) return false
    if (currentNotice && currentNotice.severity === "attention" && notice.severity !== "attention") return false
    currentNotice = notice
    noticeExpiry.restart()
    return true
  }

  function dismissNotice() {
    noticeExpiry.stop()
    currentNotice = null
  }

  function activateNotice() {
    if (!currentNotice) return
    var row = service && currentNotice.key ? service.rowByKey(currentNotice.key) : null
    if (currentNotice.kind === "needs_input" && Notices.notificationOpens(service ? service.settings : null) === "quick-chat") {
      if (row && launchQuickChat(row)) return
    }
    if (crabDisplay && currentNotice.kind === "needs_input" && (currentNotice.pendingKind === "command"
      || (row && row.state === "input" && row.pendingKind === "command"))) {
      reviewApproval(currentNotice.key)
      return
    }
    openAt(currentNotice.key)
  }

  function activateNoticeKey(key) {
    var row = service && key ? service.rowByKey(key) : null
    if (row && row.state === "input") {
      if (Notices.notificationOpens(service.settings) === "quick-chat" && launchQuickChat(row)) return
      if (row.pendingKind === "command" && crabDisplay) { reviewApproval(key); return }
    }
    openAt(key)
  }

  function launchQuickChat(row) {
    if (!row || !row.envId || !row.id || !service) return false
    var machine = service.environment(row.envId)
    if (!machine) return false
    var command = [quickChatPath, row.id, machine.url || "", row.envId]
    keyboardView = ""
    dismissNotice()
    closeIsland()
    if (opened) close()
    noticeOwner.close()
    Util.execArgv(command)
    return true
  }

  function reviewApproval(key) {
    if (!crabDisplay) { openAt(key); return }
    if (opened) close()
    noticeOwner.close()
    islandApprovalKey = key
    keyboardWindowCreated = true
    keyboardView = "approval"
  }

  function openKeyboardView(view) {
    if (keyboardView === view || (view === "home" && keyboardView === "approval")) {
      keyboardOwner.close()
      return
    }
    if (view === "home" && crabDisplay && commandApprovalPending) {
      reviewApproval("")
      return
    }
    if (opened) close()
    closeIsland()
    keyboardView = view
    keyboardWindowCreated = true
  }

  function launchT3(row) {
    var thread = row || (opened && content ? content.currentThread : null) || islandOverview.lead
    var command = [launcherPath]
    if (thread && thread.envId && thread.id) command.push(thread.envId, thread.id)
    keyboardView = ""
    if (opened) close()
    noticeOwner.close()
    Util.execArgv(command)
  }

  function updateHover() {
    if (!canHoverOpen) {
      closeHover()
    } else if (pointerOverTrigger) {
      hoverClose.stop()
      if (!hoverOpen) hoverDelay.restart()
    } else {
      hoverDelay.stop()
      if (popupHovered) hoverClose.stop()
      else if (hoverOpen) hoverClose.restart()
    }
  }

  function closeHover() {
    hoverDelay.stop()
    hoverClose.stop()
    hoverOpen = false
  }

  function closeIsland() {
    islandPinned = false
    islandApprovalKey = ""
    closeHover()
  }

  function toggleIsland() {
    if (keyboardView === "approval") { keyboardOwner.close(); return }
    keyboardView = ""
    if (opened) close()
    if (islandPinned) {
      closeIsland()
    } else if (commandApprovalPending) {
      reviewApproval("")
    } else {
      islandPinned = true
    }
  }

  onCrabDisplayChanged: if (!crabDisplay) noticeOwner.close()
  onVisibleChanged: if (!visible) {
    keyboardView = ""
    noticeOwner.close()
  }
  onCanHoverOpenChanged: updateHover()
  onPopupHoveredChanged: updateHover()
  onPointerOverTriggerChanged: updateHover()
  onIslandOpenChanged: if (service) service.openPreviews = Math.max(0, service.openPreviews + (islandOpen ? 1 : -1))
  onOpenedChanged: {
    if (service) service.openPanels = Math.max(0, service.openPanels + (opened ? 1 : -1))
    if (opened) {
      keyboardView = ""
      closeIsland()
    }
    if (!opened) dismissNotice()
    if (opened && pendingFocus) {
      var key = pendingFocus
      pendingFocus = ""
      Qt.callLater(function() { if (root.opened && root.content) root.content.focusKey(key) })
    }
  }
  onServiceChanged: if (service) service.registerWidget(root)
  Component.onDestruction: {
    if (service) {
      service.unregisterWidget(root)
      if (opened) service.openPanels = Math.max(0, service.openPanels - 1)
      if (islandOpen) service.openPreviews = Math.max(0, service.openPreviews - 1)
    }
  }

  implicitWidth: vertical ? Math.max(button.implicitWidth, launcher.implicitWidth, showMusicTicker ? spotifyButton.implicitWidth : 0)
    : button.implicitWidth + launcher.implicitWidth + spotifyButton.width
  implicitHeight: vertical ? button.implicitHeight + launcher.implicitHeight + spotifyButton.height
    : Math.max(button.implicitHeight, launcher.implicitHeight)

  readonly property color ink: button.foreground
  // The ring shows activity, not a number: the one number in the bar is the needs-you badge, so a
  // glance never has to tell two counts apart. "ring-count" puts the active count beside the ring.
  readonly property string ringText: !service ? "" : !paired ? "+" : !known ? "—" : ""
  readonly property string countValue: !service || !paired || !known ? "" : String(tally.active)
  readonly property bool showRingCount: display !== "ring-count"
  readonly property color crabColor: Palette.ensureContrast("#d97757",
    theme ? theme.bar.background : bar ? bar.background : "#202020", 4)
  readonly property var barState: ({
    screen: screenName, display: display, crabVisible: crab.visible, crabWidth: crab.width,
    crabMood: crab.mood, crabColor: String(crab.color), spritePixels: crab.pixels.length, spriteStep: crab.step,
    animationPack: animationPack, usingPack: crab.usingPack, animationFrame: crab.animationFrame, animationFrames: crab.animationFrames,
    hoverOpen: hoverOpen, popupOpen: ownsPopout, pinned: opened, islandPinned: islandPinned,
    pointerOverBar: pointerOverTrigger, pointerOverPopup: popupHovered, keyboardView: keyboardView,
    islandView: previewLoader.item ? previewLoader.item.view : "", islandProgress: islandPopup.open ? islandPopup.progress : noticePopup.progress,
    musicTickerVisible: spotifyButton.visible, musicTickerWidth: showMusicTicker ? spotifyButton.width : 0,
    musicTickerPlaying: showMusicTicker && spotifyPlaying,
    launcherVisible: launcher.visible, launcherWidth: launcher.width
  })
  // What the widget says, in words: its tooltip and its accessible name.
  readonly property string summary: !service ? "T3 Loupe: service not running"
    : !paired ? "T3 Loupe: no paired environments"
    : !known ? "T3 Loupe: not connected to T3"
    : (tally.needs ? tally.needs + (tally.needs === 1 ? " thread needs" : " threads need") + " you" : "Nothing needs you")
      + " · " + tally.working + " working · " + tally.done + " done"

  WidgetButton {
    id: button
    bar: root.bar
    width: root.vertical ? parent.width : implicitWidth
    height: root.vertical ? implicitHeight : parent.height
    text: " "
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.vertical ? -1 : glyphRow.implicitWidth + scaledHorizontalMargin * 2
    fixedHeight: root.vertical ? glyphRow.implicitHeight + scaledVerticalPadding * 2 : -1
    active: root.tally.needs > 0
    tooltipText: root.crabDisplay ? "" : root.summary
    Accessible.role: Accessible.Button
    Accessible.name: root.summary
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.MiddleButton && root.service) root.service.refresh()
      else if (root.opened) root.close()
      else if (root.crabDisplay) root.toggleIsland()
      else root.openAt("")
    }

    // Manual layout: [T3 label] ring [count] [attention badge], in a row or a column.
    Item {
      id: glyphRow
      anchors.centerIn: parent
      readonly property real gap: Style.space(5)
      readonly property var parts: [label, ring, crab, countText, badge, badgeWords].filter(function(p) { return p.visible })
      implicitWidth: {
        if (root.vertical) return Math.max.apply(null, parts.map(function(p) { return p.width }))
        var w = 0
        for (var i = 0; i < parts.length; i++) w += parts[i].width + (i ? gap : 0)
        return w
      }
      implicitHeight: {
        if (!root.vertical) return Math.max.apply(null, parts.map(function(p) { return p.height }))
        var h = 0
        for (var i = 0; i < parts.length; i++) h += parts[i].height + (i ? gap : 0)
        return h
      }
      width: implicitWidth
      height: implicitHeight

      function offset(item) {
        var pos = 0
        for (var i = 0; i < parts.length; i++) {
          if (parts[i] === item) return pos
          pos += (root.vertical ? parts[i].height : parts[i].width) + gap
        }
        return 0
      }

      // Name to the left of the ring; part of the same button, so it opens the panel too.
      Text {
        id: label
        visible: root.display === "label" && !root.vertical
        x: glyphRow.offset(label)
        anchors.verticalCenter: parent.verticalCenter
        text: "T3 Loupe"
        textFormat: Text.PlainText
        color: root.ink
        font.family: button.fontFamily
        font.pixelSize: button.fontSize
        renderType: Text.NativeRendering
      }

      ActivityRing {
        id: ring
        visible: !root.crabDisplay
        x: root.vertical ? (glyphRow.width - width) / 2 : glyphRow.offset(ring)
        y: root.vertical ? glyphRow.offset(ring) : (glyphRow.height - height) / 2
        readonly property real barSize: button.barSize || Style.bar.sizeHorizontal
        diameter: Math.max(12, Math.min(barSize - Style.space(8), Style.space(19)))
        thickness: Math.max(3, Math.round(diameter / 5))
        // Ink like its bar neighbours; what needs you in the colour of its kind, as in the panel.
        // Every arc, and the track when shown, is a 3:1 mark against the bar.
        segments: root.service ? Store.ringSegments(root.service.rows) : []
        colors: root.theme ? ({
          attention: root.theme.bar.attention, ask: root.theme.bar.ask, warning: root.theme.bar.warning,
          ink: root.ink, rest: root.theme.bar.edge, track: root.theme.bar.edge
        }) : ({ ink: root.ink, rest: root.ink, track: root.ink })
        spinning: visible && root.counts.busy > 0
        reduceMotion: root.reduceMotion
        offline: root.service !== null && root.paired && !root.known
        centerText: root.ringText
        textColor: root.ink
        fontFamily: button.fontFamily
        fontSize: Math.max(8, Math.round(diameter * 0.5))
      }

      Clawd {
        id: crab
        visible: root.crabDisplay
        x: root.vertical ? (glyphRow.width - width) / 2 : glyphRow.offset(crab)
        y: root.vertical ? glyphRow.offset(crab) : (glyphRow.height - height) / 2
        unit: Math.max(1, Math.floor((ring.barSize - Style.space(4)) / (root.vertical ? 18 : 10)))
        animationPack: root.animationPack
        allowWide: !root.vertical
        color: mood === "idle" || mood === "sleep"
          ? Palette.ensureContrast(clawPalette.idleCrab, clawPalette.bg, 4) : root.crabColor
        mood: {
          var lead = root.islandOverview.lead
          return Island.barPose(lead, lead && root.service ? root.service.details[lead.key] : null,
            root.service ? root.service.now : 0, root.known && root.paired)
        }
        animate: root.animateCrab
        thoughts: false
        sweat: root.sweating
        transform: Translate {
          y: !crab.classicAnimating ? 0 : crab.mood === "done" && crab.step % 2 === 0 ? -crab.unit
            : crab.mood === "typing" && crab.step % 2 === 1 ? -Math.floor(crab.unit / 2) : 0
        }
      }

      Text {
        id: countText
        visible: root.crabDisplay ? root.ringText !== ""
          : !root.showRingCount && !root.vertical && root.countValue !== ""
        x: root.vertical ? (glyphRow.width - width) / 2 : glyphRow.offset(countText)
        y: root.vertical ? glyphRow.offset(countText) : (glyphRow.height - height) / 2
        text: root.crabDisplay ? root.ringText : root.countValue
        textFormat: Text.PlainText
        color: root.ink
        font.family: button.fontFamily
        font.pixelSize: button.fontSize
        font.bold: true
        renderType: Text.NativeRendering
      }

      // Attention badge: how many threads are waiting on you.
      Rectangle {
        id: badge
        visible: root.tally.needs > 0
        x: root.vertical ? (glyphRow.width - width) / 2 : glyphRow.offset(badge)
        y: root.vertical ? glyphRow.offset(badge) : (glyphRow.height - height) / 2
        height: Math.round(ring.diameter * 0.78)
        width: Math.max(height, badgeText.implicitWidth + Style.space(9))
        // Filled pill while anything needs you: the one number in the bar that asks for a look. It is
        // the bar's own ink, the numeral in the bar's background: the threads it counts are of
        // several kinds (an answer, a plan, a failure), each with its colour on the ring beside it,
        // and a badge in any one of those colours, failure red say, misnamed the rest. The panel's
        // header shows the same badge. Its corners follow the shell's, square in a square theme.
        radius: Math.min(height / 2, Math.max(Style.space(2), Style.cornerRadius))
        color: root.theme ? root.theme.bar.text : root.ink
        Text {
          id: badgeText
          anchors.centerIn: parent
          text: String(root.tally.needs)
          textFormat: Text.PlainText
          color: root.theme ? root.theme.bar.background : "black"
          font.family: button.fontFamily
          font.pixelSize: Math.max(8, Math.round(ring.diameter * 0.5))
          font.bold: true
          renderType: Text.NativeRendering
        }
      }

      // What the badge counts, in words, in the bar's own type: "6 need you". A bare number in a
      // bar says nothing to someone who hasn't been told. Only in the "label" display, which is the
      // one with room for words, and only while something needs you, so the widget is this much
      // wider just when it is asking for a look.
      Text {
        id: badgeWords
        visible: badge.visible && root.display === "label" && !root.vertical
        x: glyphRow.offset(badgeWords)
        anchors.verticalCenter: parent.verticalCenter
        text: root.tally.needs === 1 ? "needs you" : "need you"
        textFormat: Text.PlainText
        color: root.ink
        font.family: button.fontFamily
        font.pixelSize: button.fontSize
        renderType: Text.NativeRendering
      }
    }
  }

  WidgetButton {
    id: launcher
    bar: root.bar
    x: root.vertical ? 0 : button.width
    y: root.vertical ? button.height : 0
    width: root.vertical ? root.width : implicitWidth
    height: root.vertical ? implicitHeight : root.height
    text: "T3 app"
    horizontalMargin: 5
    verticalPadding: 3
    tooltipText: qsTr("Open the full T3 desktop app")
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Open the full T3 desktop app")
    Accessible.onPressAction: root.launchT3()
    onPressed: mouseButton => { if (mouseButton === Qt.LeftButton) root.launchT3() }
  }

  WidgetButton {
    id: spotifyButton
    bar: root.bar
    x: root.vertical ? 0 : button.width + launcher.width
    y: root.vertical ? button.height + launcher.height : 0
    width: !root.showMusicTicker ? 0 : root.vertical ? root.width : implicitWidth
    height: !root.showMusicTicker ? 0 : root.vertical ? implicitHeight : root.height
    horizontalMargin: 6
    fixedWidth: root.vertical ? -1 : ticker.implicitWidth + scaledHorizontalMargin * 2
    fixedHeight: root.vertical ? Style.bar.iconSlot : -1
    hasVisualContent: root.showMusicTicker
    labelVisible: false
    tooltipText: qsTr("Open Music")
    Accessible.role: Accessible.Button
    Accessible.name: qsTr("Open Music — %1").arg(ticker.fullTitle)
    Accessible.onPressAction: root.openKeyboardView("music")
    onPressed: mouseButton => { if (mouseButton === Qt.LeftButton) root.openKeyboardView("music") }

    MusicTicker {
      id: ticker
      anchors.centerIn: parent
      markerSize: Math.max(1, Math.min(Style.space(27), spotifyButton.barSize - Style.space(2)))
      labelLimit: root.vertical ? 0 : Math.min(Style.space(264),
        root.screenObj ? root.screenObj.width * 0.22 : Style.space(264))
      title: root.spotifyTitle
      artist: root.spotifyArtist
      ink: spotifyButton.foreground
      animate: root.animateCrab && root.spotifyPlaying
      Accessible.ignored: true
    }
  }

  // Observe the clock and the empty stretch near it without taking input
  // from other bar widgets.
  Item {
    id: clockZone
    parent: root.barWindow ? root.barWindow.contentItem : null
    visible: root.crabDisplay && !root.vertical && root.visible && !!parent
    width: parent ? Math.min(parent.width, Style.space(560)) : 0
    height: button.barSize
    x: parent ? (parent.width - width) / 2 : 0
    y: parent && root.bar && root.bar.position === "bottom" ? parent.height - height : 0
    readonly property bool overClock: clockHover.hovered
      && !coversOtherWidget(parent, mapToItem(parent, clockHover.point.position))

    function coversOtherWidget(item, point) {
      if (!item) return false
      for (var child of item.children) {
        if (child === clockZone || child === root || !child.visible || child.width <= 0 || child.height <= 0) continue
        var local = item.mapToItem(child, point)
        if (local.x < 0 || local.y < 0 || local.x >= child.width || local.y >= child.height) continue
        var name = String(child.moduleName || "")
        if (name && name !== root.moduleName && !/(clock|active-window)$/.test(name)) return true
        if (coversOtherWidget(child, local)) return true
      }
      return false
    }

    HoverHandler {
      id: clockHover
      blocking: false
      onPointChanged: {
        if (!hovered || !clockZone.overClock || !root.animateCrab || root.ownsPopout) return
        var atOuterEdge = root.bar.position === "bottom"
          ? point.position.y >= clockZone.height - Style.space(3) : point.position.y < Style.space(3)
        if (atOuterEdge && !edgeRipple.atEdge) {
          edgeRing.origin = clockZone.mapToItem(clockZone.parent, point.position)
          rippleAnimation.restart()
        }
        edgeRipple.atEdge = atOuterEdge
      }
      onHoveredChanged: if (!hovered) edgeRipple.atEdge = false
    }
  }

  Item {
    id: edgeRipple
    parent: root.barWindow ? root.barWindow.contentItem : null
    property bool atEdge: false
    width: parent ? parent.width : 0
    height: button.barSize
    y: clockZone.y
    z: 101
    clip: true

    Rectangle {
      id: edgeRing
      property point origin
      property real diameter: 0
      x: origin.x - diameter / 2
      y: (root.bar && root.bar.position === "bottom" ? parent.height : 0) - diameter / 2
      width: diameter
      height: diameter
      radius: diameter / 2
      border.width: 2
      border.color: root.ink
      color: "transparent"
      opacity: 0
      visible: opacity > 0
      ParallelAnimation {
        id: rippleAnimation
        NumberAnimation {
          target: edgeRing; property: "diameter"; from: 8; to: Style.space(70)
          duration: Style.duration(270); easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: edgeRing; property: "opacity"; from: 0.30; to: 0
          duration: Style.duration(270); easing.type: Easing.OutCubic
        }
      }
    }
  }

  QtObject {
    id: noticeOwner
    function closeForPopoutSwitch() {
      if (root.keyboardView) root.closeIsland()
      else close()
    }
    function close() {
      root.dismissNotice()
      root.closeIsland()
    }
  }

  Timer {
    id: hoverDelay
    interval: 200
    onTriggered: {
      if (!root.canHoverOpen || !root.pointerOverTrigger) return
      if (root.bar.activePopout && root.bar.activePopout !== noticeOwner) return
      root.hoverOpen = true
    }
  }

  Timer {
    id: hoverClose
    interval: 400
    onTriggered: if (!root.pointerOverTrigger && !root.popupHovered) root.closeHover()
  }



  Timer {
    id: noticeExpiry
    interval: 7000
    onTriggered: {
      var hovered = root.opened ? root.content && root.content.noticeHovered
        : root.keyboardView ? keyboardLoader.item && keyboardLoader.item.noticeEngaged
        : root.islandOpen ? previewLoader.item && previewLoader.item.noticeHovered : noticePopup.containsMouse
      if (hovered) restart()
      else root.dismissNotice()
    }
  }

  NoticePopup {
    id: noticePopup
    anchorItem: button
    bar: root.bar
    open: !root.opened && !root.islandOpen && !root.keyboardView && !!root.currentNotice
    notice: root.currentNotice
    service: root.service
    animationPack: root.animationPack
    colors: root.theme ? root.theme.popup : ({})
    palette: clawPalette
    reduceMotion: root.reduceMotion
    onActivated: root.activateNotice()
    onDismissed: root.dismissNotice()
  }

  IslandPopup {
    id: islandPopup
    anchorItem: button
    owner: noticeOwner
    bar: root.bar
    pinned: root.islandPinned
    open: !root.opened && root.islandOpen
    reduceMotion: root.reduceMotion
    tint: clawPalette.surfaceBottom
    darkFalloff: clawPalette.mix(clawPalette.island, clawPalette.shadowDark, 0.22)
    rim: clawPalette.rim
    highlight: clawPalette.shadowLight
    islandHeight: (previewLoader.item ? previewLoader.item.implicitHeight : Style.space(220)) + padding + edgePadding

    Loader {
      id: previewLoader
      anchors.fill: parent
      active: islandPopup.visible
      sourceComponent: IslandPanel {
        palette: clawPalette
        service: root.service
        overview: root.islandOverview
        approvalKey: root.islandApprovalKey
        animationPack: root.animationPack
        active: root.islandOpen
        pinned: root.islandPinned
        reduceMotion: !root.animateCrab
        notice: root.currentNotice
        onCloseRequested: root.closeIsland()
        onThreadRequested: key => root.openAt(key)
        onFullRequested: root.openAt("")
        onLaunchRequested: row => root.launchT3(row)
        onQuickChatRequested: row => root.launchQuickChat(row)
        onNoticeActivated: root.activateNotice()
        onNoticeDismissed: root.dismissNotice()
      }
    }
  }

  QtObject {
    id: keyboardOwner
    function close() { root.keyboardView = ""; root.islandApprovalKey = "" }
  }

  Loader {
    id: keyboardLoader
    active: root.keyboardWindowCreated
    sourceComponent: CenteredWindow {
      id: keyboardWindow
      readonly property bool noticeEngaged: keyboardIsland.noticeHovered || keyboardIsland.noticeFocused
      open: root.keyboardView !== ""
      bar: root.bar
      owner: keyboardOwner
      screen: root.screenObj
      palette: clawPalette
      reduceMotion: root.reduceMotion
      onOpenChanged: if (open) Qt.callLater(function() { if (open) keyboardIsland.forceActiveFocus() })

      IslandPanel {
        id: keyboardIsland
        anchors.fill: parent
        palette: clawPalette
        service: root.service
        overview: root.islandOverview
        approvalKey: root.islandApprovalKey
        approvalOnly: root.keyboardView === "approval"
        animationPack: root.animationPack
        active: root.keyboardView !== ""
        pinned: true
        keyboardMode: true
        notice: root.currentNotice
        onNoticeActivated: root.activateNotice()
        onNoticeDismissed: {
          root.dismissNotice()
          keyboardIsland.forceActiveFocus()
        }
        availableHeight: keyboardWindow.card.tallest - 2 * keyboardWindow.padding
        reduceMotion: root.reduceMotion
        onCloseRequested: keyboardOwner.close()
        onThreadRequested: key => root.openAt(key)
        onFullRequested: root.openAt("")
        onLaunchRequested: row => root.launchT3(row)
        onQuickChatRequested: row => root.launchQuickChat(row)
        Component.onCompleted: if (root.keyboardView) view = root.keyboardView === "approval" ? "home" : root.keyboardView
        Connections {
          target: root
          function onKeyboardViewChanged() {
            if (root.keyboardView) keyboardIsland.view = root.keyboardView === "approval" ? "home" : root.keyboardView
          }
        }
      }
    }
  }

  Loader {
    id: dropdownLoader
    active: !root.centered
    sourceComponent: KeyboardPanel {
      id: panel
      readonly property alias panelContent: dropContent
      anchorItem: button
      owner: root
      bar: root.bar
      open: root.opened
      focusTarget: dropContent.keyCatcher
      contentWidth: panel.fittedContentWidth(Style.space(root.panelWidth + Math.max(0, Typo.bump) * 36))
      contentHeight: panel.fittedContentHeight(dropContent.implicitHeight, Style.space(820))

      // Opaque reading surface regardless of popup translucency.
      Rectangle {
        anchors.fill: parent
        anchors.margins: -panel.padding
        radius: Math.max(0, Style.cornerRadius - Border.top(panel.borderSpec))
        color: root.theme ? root.theme.popup.background : Omarchy.Color.popups.background
      }

      ThreadsPanel {
        id: dropContent
        anchors.fill: parent
        service: root.service
        opened: root.opened
        animationPack: root.animationPack
        reduceMotion: root.reduceMotion
        notice: root.currentNotice
        onNoticeActivated: root.activateNotice()
        onNoticeDismissed: root.dismissNotice()
        onCloseRequested: root.close()
        onSwitchRequested: function(direction) { root.switchPanel(direction) }
        onLayoutToggleRequested: root.toggleLayout()
      }
    }
  }

  Loader {
    id: centeredLoader
    active: root.centered
    sourceComponent: CenteredWindow {
      id: floating
      readonly property alias panelContent: floatContent
      open: root.opened
      bar: root.bar
      owner: root
      screen: root.screenObj
      palette: clawPalette
      reduceMotion: root.reduceMotion
      onOpenChanged: if (open) Qt.callLater(function() { floatContent.keyCatcher.forceActiveFocus() })

      ThreadsPanel {
        id: floatContent
        anchors.fill: parent
        service: root.service
        opened: root.opened
        animationPack: root.animationPack
        centered: true
        gutter: floating.padding
        reduceMotion: root.reduceMotion
        notice: root.currentNotice
        onNoticeActivated: root.activateNotice()
        onNoticeDismissed: root.dismissNotice()
        onCloseRequested: root.close()
        onSwitchRequested: function(direction) { root.switchPanel(direction) }
        onLayoutToggleRequested: root.toggleLayout()
      }
    }
  }
}

import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../lib/Palette.js" as Palette

// The crab's colors, worked out from the theme's ink (fg) and paper (bg), so
// light and dark themes both read. On a monochrome desktop orange means
// "Claude is doing something"; anything idle is gray, amber needs you, and
// green / red are done / failed.
QtObject {
  id: root

  property color fg: Commons.Color.foreground
  property color bg: Commons.Color.background
  // Kept for older preview callers; soft-UI surfaces derive from the active
  // theme background below so the bar remains the surrounding canvas.
  property color barColor: "transparent"
  property color accentColor: Commons.Color.accent
  readonly property var soft: Palette.deriveSoftUI({ background: bg, foreground: fg, accent: accentColor })

  function luminance(c) {
    function ch(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b)
  }
  function mix(a, b, t) {
    a = Qt.color(a); b = Qt.color(b)
    return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
  }
  function alpha(c, a) { c = Qt.color(c); return Qt.rgba(c.r, c.g, c.b, a) }
  // Black or white text on a filled color, whichever reads.
  function onFill(c) { return luminance(Qt.color(c)) > 0.4 ? "#101315" : "#ffffff" }

  // Dark ink means a light theme.
  readonly property bool light: luminance(fg) < 0.5

  // Text: strong for names and headlines, muted for captions, dim for done steps.
  // (Mixed toward the paper, not Qt.darker, which only darkens dark ink further.)
  readonly property color strong: soft.text
  readonly property color muted: soft.textDim
  readonly property color dim: mix(fg, bg, 0.5)

  // #D97757 is under 3:1 on white; #C15F3C is about 4:1.
  readonly property color crab: soft.text
  readonly property color idleCrab: muted
  readonly property color needsYou: soft.textDim
  readonly property color needsYouText: soft.textDim
  readonly property color done: soft.textDim
  readonly property color failed: soft.textDim
  // Out of usage: a session stopped by the limit, not by anything it did.
  readonly property color limit: soft.textDim
  // The posture nudge: calm, not a session's status.
  readonly property color posture: soft.textDim
  // The island: near-black (Solitude's darker background) holding cards one
  // step lighter; the peek and menus sit one step above those.
  readonly property color island: soft.canvas
  readonly property color card: soft.canvas
  readonly property color raised: soft.raised
  readonly property color well: soft.inset
  readonly property color hairline: alpha(fg, 0.07)
  readonly property color line: alpha(fg, 0.12)

  // Pills: the main action filled with ink, the rest a faint wash.
  readonly property color primary: soft.accent
  readonly property color primaryInk: soft.accentInk
  readonly property color secondary: alpha(fg, 0.10)

  readonly property string uiFamily: Qt.application.font.family
  readonly property color surfaceTop: soft.raised
  readonly property color surfaceBottom: soft.canvas
  readonly property color glassTop: mix(surfaceTop, fg, light ? 0.045 : 0.10)
  readonly property color glassBottom: mix(surfaceTop, fg, light ? 0.09 : 0.02)
  readonly property color rim: soft.rim
  readonly property color shine: soft.shadowLight
  readonly property color inset: soft.inset
  readonly property color selected: soft.raised
  readonly property color focus: soft.accent
  readonly property color shadowLight: soft.shadowLight
  readonly property color shadowDark: soft.shadowDark

  // Frosted island: the theme canvas over Hyprland's popup blur, which skips
  // pixels below popups_ignorealpha (0.2), so keep these well above it.
  readonly property color glassTint: alpha(soft.canvas, 0.74)
  readonly property color glassFalloff: alpha(mix(soft.canvas, soft.shadowDark, 0.22), 0.84)
  readonly property color glassEdge: light ? alpha("#ffffff", 0.6) : alpha(fg, 0.10)
  readonly property color glassShine: light ? alpha("#ffffff", 0.8) : alpha(fg, 0.06)
  // The island's edge glow, kept faint enough that the blur ignores it.
  readonly property color glassGlow: alpha(fg, 0.3)
  // Neumorphic lift for solid cards on the glass: neutral light up-left,
  // dark down-right (soft.shadowLight leans toward the accent, so not that).
  readonly property color liftLight: light ? alpha("#ffffff", 0.75) : alpha("#ffffff", 0.045)
  readonly property color liftDark: alpha("#000000", light ? 0.18 : 0.6)
}

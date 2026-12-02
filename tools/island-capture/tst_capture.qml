import QtQuick
import QtTest
import "../../components"

TestCase {
  id: tc
  name: "IslandCapture"
  when: windowShown
  visible: true
  width: 800
  height: 240

  readonly property color barColor: "#20242a"
  readonly property var colors: ({
    text: "#f1f2f3", textDim: "#b7bbc1", surface: "#30343a", surfaceRaised: "#3a3f46",
    accent: "#d97757", ask: "#e8a317", success: "#2da44e", attention: "#d1242f", warning: "#a371f7"
  })
  readonly property QtObject fakePalette: QtObject {
    property color card: "#25292f"
    property color crab: "#d97757"
    property color idleCrab: "#b7bbc1"
    property color needsYou: "#e8a317"
    property color done: "#2da44e"
    property color failed: "#d1242f"
    property color limit: "#a371f7"
    property color posture: "#3cbfc0"
    property color fg: "#f1f2f3"
    function mix(a, b, amount) { return a }
    function onFill(value) { return "#101315" }
  }
  readonly property var notice: ({
    kind: "completed", severity: "info", title: "A T3 run finished",
    body: "Open T3 Loupe for details."
  })

  Rectangle { x: 0; y: 0; width: parent.width; height: 44; color: barColor; antialiasing: false }

  Item {
    id: afterFrame
    width: parent.width
    height: parent.height
    visible: true
    Rectangle { width: parent.width; height: 44; color: barColor; antialiasing: false }
    IslandSurface {
      x: 200; y: 44; width: 400; height: 96
      edge: "top"; barBackground: barColor; tint: barColor; alpha: 1
      rim: "#554a5058"; shoulderRadius: 12; cornerRadius: 22
    }
    NoticeCard {
      objectName: "noticeCapture"
      x: 210; y: 54; width: 380; height: 76
      notice: tc.notice; colors: tc.colors; islandPalette: tc.fakePalette
      reduceMotion: true; integrated: true
    }
  }

  Item {
    id: beforeFrame
    width: parent.width
    height: parent.height
    visible: false
    Rectangle { width: parent.width; height: 44; color: barColor; antialiasing: false }
    Rectangle {
      x: 200; y: 52; width: 400; height: 96; radius: 24
      color: "#25292f"; border.width: 1; border.color: "#554a5058"
      NoticeCard {
        x: 8; y: 8; width: parent.width - 16; height: 80
        notice: tc.notice; colors: tc.colors; islandPalette: tc.fakePalette
        reduceMotion: true
      }
    }
  }

  function save(item, path) {
    var done = false, ok = false
    var accepted = item.grabToImage(function(result) {
      ok = result.saveToFile(path)
      done = true
    })
    verify(accepted, "grabToImage rejected capture for " + path)
    tryVerify(function() { return done }, 5000)
    verify(ok, "could not save " + path)
  }

  function test_captureBeforeAndAfter() {
    beforeFrame.visible = true
    save(beforeFrame, "/home/daz/aihub-plans/screenshots/loupe-island/before.png")
    beforeFrame.visible = false
    afterFrame.visible = true
    save(afterFrame, "/home/daz/aihub-plans/screenshots/loupe-island/after.png")
  }
}

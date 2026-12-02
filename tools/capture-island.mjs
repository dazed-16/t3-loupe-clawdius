import { spawnSync } from "node:child_process";
import { cpSync, existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const runner = ["/usr/lib/qt6/bin/qmltestrunner", "/usr/bin/qmltestrunner6", "/usr/bin/qmltestrunner"].find(existsSync);
if (!runner) throw new Error("qmltestrunner is required for the offscreen capture");
const root = new URL("../", import.meta.url).pathname;
const captureDir = "/home/daz/aihub-plans/screenshots/loupe-island";
const tmp = mkdtempSync(join(tmpdir(), "loupe-island-capture-"));
try {
  mkdirSync(captureDir, { recursive: true });
  for (const folder of ["components", "lib", "tools/island-capture"]) {
    cpSync(join(root, folder), join(tmp, folder), { recursive: true });
  }
  const configDir = join(tmp, "config");
  mkdirSync(configDir, { recursive: true });
  const atlas = process.env.T3_LOUPE_CAPTURE_ATLAS;
  if (!atlas) throw new Error("Set T3_LOUPE_CAPTURE_ATLAS to an installed Codex pet atlas");
  cpSync(atlas, join(tmp, "tools/island-capture/collie.png"));
  cpSync(join(root, "ThreadsPanel.qml"), join(tmp, "ThreadsPanel.qml"));
  mkdirSync(join(tmp, "qs/Commons"), { recursive: true });
  writeFileSync(join(tmp, "qs/Commons/qmldir"), "module qs.Commons\nsingleton Style 1.0 Style.qml\nsingleton Color 1.0 Color.qml\nsingleton I18n 1.0 I18n.qml\n");
  writeFileSync(join(tmp, "qs/Commons/Style.qml"), `pragma Singleton
import QtQuick
QtObject {
  property int cornerRadius: 8
  property bool reduceMotion: true
  property var spacing: QtObject { property int popupPadding: 12 }
  property var font: QtObject {
    property string family: "Sans"; property string resolvedFamily: "Sans"
    property int bodySmall: 12; property int body: 14; property int subtitle: 16
    property int title: 18; property int heading: 20; property int display: 24
  }
  function space(value) { return value }
  function duration(value) { return value }
}
`);
  writeFileSync(join(tmp, "qs/Commons/Color.qml"), `pragma Singleton
import QtQuick
QtObject { property color foreground: "#bdbfad"; property color background: "#070703"; property color accent: "#d5e86d"; property color urgent: "#d5e86d" }
`);
  writeFileSync(join(tmp, "qs/Commons/I18n.qml"), `pragma Singleton
import QtQuick
QtObject { property bool rightToLeft: false; property string formatLocale: "en_US" }
`);
  mkdirSync(join(tmp, "qs/Ui"), { recursive: true });
  writeFileSync(join(tmp, "qs/Ui/qmldir"), "module qs.Ui\nButton 1.0 Button.qml\nButtonGroup 1.0 ButtonGroup.qml\nPanelSectionHeader 1.0 PanelSectionHeader.qml\nPanelKeyCatcher 1.0 PanelKeyCatcher.qml\n");
  writeFileSync(join(tmp, "qs/Ui/Button.qml"), `import QtQuick
Rectangle { property string text: ""; property color foreground: "white"; property color accent: foreground; property bool bordered: false; property bool focusable: false; property string fontFamily: "Sans"; property real fontSize: 12; signal clicked(); implicitWidth: Math.max(72, label.implicitWidth + 18); implicitHeight: 26; radius: 8; color: text.indexOf("Approve") >= 0 ? accent : "transparent"; border.width: bordered ? 1 : 0; border.color: text.indexOf("Approve") >= 0 ? accent : "#23251a"; Text { id: label; anchors.centerIn: parent; text: parent.text; color: parent.text.indexOf("Approve") >= 0 ? "#070703" : parent.foreground; font.family: parent.fontFamily; font.pixelSize: parent.fontSize } }
`);
  writeFileSync(join(tmp, "qs/Ui/ButtonGroup.qml"), `import QtQuick
Row { property var options: []; property string value: ""; property color foreground: "white"; property color background: "black"; property color accent: "white"; property string fontFamily: "Sans"; property real fontSize: 12; property bool focusable: false; signal changed(string value) }
`);
  writeFileSync(join(tmp, "qs/Ui/PanelSectionHeader.qml"), `import QtQuick
Text { property color foreground: "white"; property string fontFamily: "Sans"; property real fontSize: 12; color: foreground; font.pixelSize: fontSize }
`);
  writeFileSync(join(tmp, "qs/Ui/PanelKeyCatcher.qml"), `import QtQuick
FocusScope { property bool blocked: false; signal moveRequested(int dx, int dy); signal activateRequested(); signal returnRequested(); signal closeRequested(); signal deleteRequested(); signal tabRequested(int direction); signal textKey(string text) }
`);
  mkdirSync(join(tmp, "Quickshell/Services/Mpris"), { recursive: true });
  writeFileSync(join(tmp, "Quickshell/Services/Mpris/qmldir"), "module Quickshell.Services.Mpris\nsingleton Mpris 1.0 Mpris.qml\n");
  writeFileSync(join(tmp, "Quickshell/Services/Mpris/Mpris.qml"), `pragma Singleton
import QtQuick
QtObject { readonly property QtObject players: QtObject { property var values: [] } }
`);
  const result = spawnSync(runner, ["-import", tmp, "-input", join(tmp, "tools/island-capture")], {
    env: { ...process.env, T3_LOUPE_CONFIG_DIR: configDir, QT_QPA_PLATFORM: "offscreen", QML_DISABLE_DISK_CACHE: "1" },
    encoding: "utf8",
    timeout: 60_000,
  });
  process.stdout.write(result.stdout || "");
  process.stderr.write(result.stderr || "");
  if (result.status !== 0) process.exitCode = result.status || 1;
} finally {
  rmSync(tmp, { recursive: true, force: true });
}

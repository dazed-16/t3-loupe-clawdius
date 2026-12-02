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
  mkdirSync(join(tmp, "qs/Commons"), { recursive: true });
  writeFileSync(join(tmp, "qs/Commons/qmldir"), "module qs.Commons\nsingleton Style 1.0 Style.qml\n");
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
  const result = spawnSync(runner, ["-import", tmp, "-input", join(tmp, "tools/island-capture")], {
    env: { ...process.env, QT_QPA_PLATFORM: "offscreen", QML_DISABLE_DISK_CACHE: "1" },
    encoding: "utf8",
    timeout: 60_000,
  });
  process.stdout.write(result.stdout || "");
  process.stderr.write(result.stderr || "");
  if (result.status !== 0) process.exitCode = result.status || 1;
} finally {
  rmSync(tmp, { recursive: true, force: true });
}

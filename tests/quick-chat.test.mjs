import test from "node:test";
import assert from "node:assert/strict";
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

const source = new URL("../bin/quick-chat", import.meta.url).pathname;

test("Quick Chat launcher passes the paired thread, server, and environment as argv", () => {
  const dir = mkdtempSync(join(tmpdir(), "loupe-quick-chat-"));
  const bin = join(dir, "bin");
  mkdirSync(bin);
  const log = join(dir, "argv.json");
  writeFileSync(join(bin, "aihub"), `#!/bin/bash\nprintf '%s\\n' "$@" > "$LOUPE_TEST_LOG"\n`, { mode: 0o755 });
  const result = spawnSync(source, ["thread:provider%3Achild", "https://loupe.example", "env-1"], {
    env: { ...process.env, PATH: bin, LOUPE_TEST_LOG: log }, encoding: "utf8",
  });
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(readFileSync(log, "utf8").trim().split("\n"), [
    "--quick-chat", "thread:provider%3Achild", "--server", "https://loupe.example", "--environment", "env-1",
  ]);
});

test("Quick Chat launcher uses ~/.local/bin/aihub when it is not on PATH", () => {
  const dir = mkdtempSync(join(tmpdir(), "loupe-quick-chat-home-"));
  mkdirSync(join(dir, ".local/bin"), { recursive: true });
  const log = join(dir, "argv.json");
  writeFileSync(join(dir, ".local/bin/aihub"), `#!/bin/bash\nprintf '%s\\n' "$@" > "$LOUPE_TEST_LOG"\n`, { mode: 0o755 });
  const result = spawnSync(source, ["thread-1", "https://loupe.example", "env-1"], {
    env: { ...process.env, HOME: dir, PATH: join(dir, "empty-bin"), LOUPE_TEST_LOG: log }, encoding: "utf8",
  });
  assert.equal(result.status, 0, result.stderr);
  assert.match(readFileSync(log, "utf8"), /^--quick-chat\nthread-1\n--server\n/);
});

test("Quick Chat launcher falls back to focus-t3 when AI Hub is missing", () => {
  const dir = mkdtempSync(join(tmpdir(), "loupe-quick-chat-fallback-"));
  const plugin = join(dir, "plugin");
  const home = join(dir, "home");
  mkdirSync(join(plugin, "bin"), { recursive: true });
  mkdirSync(home);
  const log = join(dir, "fallback.json");
  writeFileSync(join(plugin, "bin/quick-chat"), readFileSync(source));
  writeFileSync(join(plugin, "bin/focus-t3"), `#!/bin/bash\nprintf '%s\\n' "$@" > "$LOUPE_TEST_LOG"\n`, { mode: 0o755 });
  const emptyBin = join(dir, "empty-bin");
  mkdirSync(emptyBin);
  writeFileSync(join(emptyBin, "dirname"), `#!/bin/bash\nprintf '%s\\n' "$LOUPE_TEST_PLUGIN/bin"\n`, { mode: 0o755 });
  const result = spawnSync("/bin/bash", [join(plugin, "bin/quick-chat"), "env-1", "thread-1", "https://loupe.example", "env-1"], {
    env: { ...process.env, HOME: home, PATH: emptyBin, LOUPE_TEST_PLUGIN: plugin, LOUPE_TEST_LOG: log }, encoding: "utf8",
  });
  // Extra arguments are rejected before the fallback can run.
  assert.equal(result.status, 2, result.stderr);
  const valid = spawnSync("/bin/bash", [join(plugin, "bin/quick-chat"), "thread-1", "https://loupe.example", "env-1"], {
    env: { ...process.env, HOME: home, PATH: emptyBin, LOUPE_TEST_PLUGIN: plugin, LOUPE_TEST_LOG: log }, encoding: "utf8",
  });
  assert.equal(valid.status, 0, valid.stderr);
  assert.deepEqual(readFileSync(log, "utf8").trim().split("\n"), ["env-1", "thread-1"]);
  const noUrl = spawnSync("/bin/bash", [join(plugin, "bin/quick-chat"), "thread-1", "", "env-1"], {
    env: { ...process.env, HOME: home, PATH: emptyBin, LOUPE_TEST_PLUGIN: plugin, LOUPE_TEST_LOG: log }, encoding: "utf8",
  });
  assert.equal(noUrl.status, 0, noUrl.stderr);
  assert.deepEqual(readFileSync(log, "utf8").trim().split("\n"), ["env-1", "thread-1"]);
});

test("Quick Chat launcher rejects invalid IDs before starting either executable", () => {
  const result = spawnSync(source, ["../thread", "https://loupe.example", "env-1"], { encoding: "utf8" });
  assert.equal(result.status, 2);
});

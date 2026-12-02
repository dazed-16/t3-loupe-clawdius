import test from "node:test";
import assert from "node:assert/strict";
import { loadQmlJs } from "./lib/qml-js.mjs";

const root = new URL("../", import.meta.url).pathname;
const Island = loadQmlJs(`${root}lib/IslandModel.js`);

test("agents projects active children, matches providers, and deduplicates task references", () => {
  const rows = [
    { key: "e:root", id: "root", envId: "e", subagentTasks: [
      { taskId: "task", title: "Inspect UI", provider: "claude", childThreadId: "child" },
      { taskId: "task2", title: "duplicate", provider: "claude", childThreadId: "child" },
      { taskId: "task3", title: "No thread yet", provider: "other", childThreadId: "" },
      { taskId: "task4", title: "Not in visible rows", provider: "", model: "deepseek-r1", childThreadId: "hidden" },
    ] },
    { key: "e:child", id: "child", envId: "e", parentId: "root", subagent: true, state: "working",
      title: "Inspect UI", provider: "claude", model: "claude-opus", activity: [] },
    { key: "e:orphan", id: "orphan", envId: "e", parentId: "", subagent: true, state: "working",
      title: "Find issue", provider: "deepseek", model: "r1", currentTool: "", activity: [] },
    { key: "e:idle", id: "idle", envId: "e", parentId: "root", subagent: true, state: "idle", title: "Done" },
  ];
  const result = Island.agents(rows, [{ id: "e", state: "live", stale: false, providers: [{ id: "claude", name: "Claude Code" }] }], {});
  assert.equal(result.length, 4);
  assert.deepEqual(Array.from(result, a => [a.id, a.provider, a.model, a.openable]), [
    ["child", "Claude Code", "claude-opus", true], ["orphan", "DeepSeek", "r1", true],
    ["", "other", "", false], ["hidden", "DeepSeek", "deepseek-r1", false],
  ]);
  assert.equal(Island.agents(rows, [{ id: "e", state: "offline", stale: true, providers: [] }], {}).length, 0);
});

test("agents only expose a reported running tool label", () => {
  const rows = [{ key: "e:c", id: "c", envId: "e", parentId: "r", subagent: true, state: "working",
    title: "Task", provider: "mystery", model: "", currentTool: "", activity: [
      { status: "completed", label: "Read file" }, { status: "running", label: "Searching" },
    ] }];
  const result = Island.agents(rows, [{ id: "e", state: "live", stale: false, providers: [] }], {});
  assert.equal(result[0].providerFamily, "mystery");
  assert.equal(result[0].tool, "");
  assert.equal(result[0].provider, "mystery");
  assert.equal(result[0].model, "");
});

test("agents includes active sessions and provider-native subagents without active child shells", () => {
  const rows = [
    { key: "e:root", id: "root", envId: "e", state: "working", title: "Parent session", provider: "personal",
      watchedSubagents: [
        { id: "native", childThreadId: "", title: "Delegated task", provider: "claudeAgent", model: "claude-haiku", status: "running" },
        { id: "pending", childThreadId: "child", title: "Starting task", provider: "codex", model: "gpt-6.2-sol", status: "pending" },
      ],
      subagentTasks: [{ taskId: "pending", childThreadId: "child", title: "Duplicate shell task" }],
    },
    { key: "e:child", id: "child", envId: "e", state: "idle", parentId: "root", subagent: true, title: "Child shell" },
    { key: "e:failed", id: "failed", envId: "e", state: "failed", parentId: "root", subagent: true, title: "Failed child" },
  ];
  const result = Island.agents(rows, [{ id: "e", state: "live", providers: [{ id: "personal", name: "Personal", driver: "codex" }] }], {});
  assert.deepEqual(Array.from(result, entry => [entry.title, entry.role, entry.state, entry.openable]), [
    ["Delegated task", "subagent", "working", false],
    ["Starting task", "subagent", "queued", true],
    ["Parent session", "session", "working", true],
  ]);
  assert.deepEqual(Array.from(result, entry => entry.providerFamily), ["claude", "codex", "codex"]);
});

const Pets = loadQmlJs(`${root}lib/Pets.js`);

test("provider pets override the rotation and fall back to the existing choice", () => {
  const installed = [{ id: "red-panda", url: "panda.png" }, { id: "collie", url: "collie.png" }];
  const rotation = ["red-panda"];
  const settings = { codex: "collie", claude: "clawd", cursor: "collie" };
  const providers = [{ id: "e", providers: [{ id: "personal", driver: "codex", name: "Personal" }] }];
  for (const [raw, family, atlas] of [
    ["codex", "codex", "collie.png"], ["personal", "codex", "collie.png"],
    ["claudeAgent", "claude", ""], ["Claude Code", "claude", ""], ["claude", "claude", ""],
    ["cursor", "cursor", "panda.png"],
  ]) {
    assert.equal(Island.threadProviderFamily(raw, "e", providers), family);
    assert.equal(Pets.atlasFor("thread", rotation, installed, family, settings), atlas);
  }
  for (const setting of [{ codex: "auto" }, {}, undefined, { codex: "uninstalled" }]) {
    assert.equal(Pets.atlasFor("thread", rotation, installed, "codex", setting), "panda.png");
    assert.equal(Pets.atlasFor("thread", [], installed, "codex", setting), "");
  }
  assert.equal(Pets.atlasFor("thread", [], installed, "codex", settings), "collie.png");
});

import test from "node:test";
import assert from "node:assert/strict";
import { loadQmlJs } from "./lib/qml-js.mjs";

const placement = loadQmlJs(new URL("../lib/IslandPlacement.js", import.meta.url).pathname);

test("island attaches to the bar window edge in every orientation", () => {
  const barWidth = 1200, barHeight = 48, popupWidth = 400, popupHeight = 96;
  const top = placement.popupRect("top", barWidth, barHeight, popupWidth, popupHeight, 0);
  assert.equal(top.y, barHeight);

  const bottom = placement.popupRect("bottom", barWidth, barHeight, popupWidth, popupHeight, 0);
  assert.equal(bottom.y + popupHeight, 0);

  const left = placement.popupRect("left", 48, 900, popupWidth, popupHeight, 0);
  assert.equal(left.x, 48);

  const right = placement.popupRect("right", 48, 900, popupWidth, popupHeight, 0);
  assert.equal(right.x + popupWidth, 0);
});

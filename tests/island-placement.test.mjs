import test from "node:test";
import assert from "node:assert/strict";
import { loadQmlJs } from "./lib/qml-js.mjs";

const placement = loadQmlJs(new URL("../lib/IslandPlacement.js", import.meta.url).pathname);

test("island attaches to the visible bar edge inside a tall bar window", () => {
  const windowWidth = 1200, windowHeight = 900, barThickness = 48, popupWidth = 400, popupHeight = 96;
  const top = placement.popupRect("top", windowWidth, windowHeight, popupWidth, popupHeight, barThickness, 0);
  assert.equal(top.y, barThickness, "the bar window reserves most of its height for popouts");
  assert.notEqual(top.y, windowHeight);

  const bottom = placement.popupRect("bottom", windowWidth, windowHeight, popupWidth, popupHeight, barThickness, 0);
  assert.equal(bottom.y + popupHeight, windowHeight - barThickness);

  const left = placement.popupRect("left", 1200, windowHeight, popupWidth, popupHeight, barThickness, 0);
  assert.equal(left.x, barThickness);

  const right = placement.popupRect("right", 1200, windowHeight, popupWidth, popupHeight, barThickness, 0);
  assert.equal(right.x + popupWidth, 1200 - barThickness);
});

test("the popup mask is present exactly while the window is visible", () => {
  const surface = { id: "visible island geometry" };
  assert.equal(placement.maskItem(true, surface), surface);
  assert.equal(placement.maskItem(false, surface), null);
});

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

test("the pill clears the visible bar by 9 px and stays centered in a tall window", () => {
  const width = 1200, height = 900, thickness = 44;
  const pillWidth = 400, pillHeight = 64, shadowMargin = 3;
  const top = placement.noticeRect("top", width, height, pillWidth, pillHeight, thickness, shadowMargin);
  assert.equal(top.x + pillWidth / 2, width / 2);
  assert.equal(top.y + shadowMargin, thickness + 9);

  const bottom = placement.noticeRect("bottom", width, height, pillWidth, pillHeight, thickness, shadowMargin);
  assert.equal(height - thickness - (bottom.y + pillHeight - shadowMargin), 9);
});

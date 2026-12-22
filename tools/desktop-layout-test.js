#!/usr/bin/env node
// Tests where the desktop icons go (shell/desktop-layout.js), on this Mac.
//
//   node tools/desktop-layout-test.js
const fs = require("fs"), path = require("path"), assert = require("assert");
const source = fs.readFileSync(path.join(__dirname, "../shell/desktop-layout.js"), "utf8").replace(".pragma library", "");
const L = new Function(source + "; return { place, move, decode, encode, rows, ICON_W, ICON_H, NEAR_X, NEAR_Y };")();

function noOverlap(spots, width, height) {
    const list = Object.values(spots);
    list.forEach((a, i) => {
        assert(a.y >= 0 && a.y <= height - L.ICON_H, "inside the height");
        list.slice(i + 1).forEach(b =>
            assert(Math.abs(a.x - b.x) >= L.NEAR_X || Math.abs(a.y - b.y) >= L.NEAR_Y, "icons cover each other"));
    });
}
const names = n => Array.from({ length: n }, (_, i) => "f" + i);
const big = [1920, 886], small = [1024, 406];

// Without saved places: columns from the top-left
let spots = L.place(names(10), {}, ...big, null);
assert.deepStrictEqual(spots.f0, { x: 24, y: 0 });
assert.deepStrictEqual(spots.f1, { x: 24, y: 108 });
assert.deepStrictEqual(spots.f8, { x: 128, y: 0 });

// Dragging one icon keeps all the others where they are
let saved = L.move(names(10), {}, spots, ["f1"], 1800, 700, ...big);
let after = L.place(names(10), saved, ...big, null);
names(10).filter(n => n !== "f1").forEach(n => assert.deepStrictEqual(after[n], spots[n], n + " moved"));
assert.deepStrictEqual(after.f1, { x: 1824, y: 794 });    // clamped to the bottom right

// On a smaller screen it keeps its corner, and on the big one again its exact place
const little = L.place(names(10), saved, ...small, null);
assert.deepStrictEqual(little.f1, { x: 1024 - L.ICON_W - 8, y: 406 - L.ICON_H });
noOverlap(little, ...small);
assert.deepStrictEqual(L.place(names(10), saved, ...big, null), after);

// Dropped onto another icon: next to it
saved = L.move(names(10), saved, after, ["f1"], after.f2.x - after.f1.x + 5, after.f2.y - after.f1.y, ...big);
noOverlap(L.place(names(10), saved, ...big, null), ...big);

// A selection keeps its shape
saved = L.move(names(10), {}, spots, ["f0", "f1"], 600, 300, ...big);
after = L.place(names(10), saved, ...big, null);
assert.deepStrictEqual([after.f0, after.f1], [{ x: 624, y: 300 }, { x: 624, y: 408 }]);

// A new icon takes a free spot, or the one asked for
after = L.place(names(11), saved, ...big, null);
assert.deepStrictEqual(after.f10, { x: 24, y: 0 });
assert.deepStrictEqual(L.place(names(11), saved, ...big, { x: 900, y: 500 }).f10, { x: 900, y: 500 });
noOverlap(after, ...big);

// More icons than fit: they go on to the right, without covering each other
spots = L.place(names(60), {}, ...small, null);
noOverlap(spots, ...small);
saved = L.move(names(60), {}, spots, ["f0"], 500, 100, ...small);
noOverlap(L.place(names(60), saved, ...small, null), ...small);

// Everything saved in one corner of a big screen still fits a small one
saved = {};
names(30).forEach((n, i) => saved[n] = L.encode(1700 + (i % 2) * 100, 100, ...big));
noOverlap(L.place(names(30), saved, ...small, null), ...small);

// A damaged file is no problem
noOverlap(L.place(names(3), { f0: null, f1: { x: "a" }, f2: 7 }, ...big, null), ...big);

console.log("desktop layout: all tests passed");

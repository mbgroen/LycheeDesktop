.pragma library

// Where the desktop icons go (Desktop.qml). Tested by tools/desktop-layout-test.js.
//
// A saved place is { x, y, r, b }: x from the left edge, or from the right when r,
// and y from the top, or from the bottom when b. Every icon is measured from the
// nearest edges, so it keeps its corner on a screen of another size.

var ICON_W = 88, ICON_H = 92;         // one icon
var STEP_X = 104, STEP_Y = 108;       // the columns of icons without a place of their own
var LEFT = 24;                        // room left and right of the columns
var NEAR_X = 92, NEAR_Y = 96;         // closer than this, two icons would cover each other

function rows(height) { return Math.max(1, Math.floor((height + STEP_Y - ICON_H) / STEP_Y)); }

// The width the icons may use: the screen, or more when they do not all fit on it
function areaWidth(count, width, height) {
    return Math.max(width, Math.ceil(count / rows(height)) * STEP_X + 2 * LEFT);
}

function clamp(v, max) { return Math.round(Math.max(0, Math.min(v, max))); }

function encode(x, y, width, height) {
    var maxX = width - ICON_W, maxY = height - ICON_H;
    var r = x > maxX / 2, b = y > maxY / 2;
    return { x: Math.round(r ? maxX - x : x), y: Math.round(b ? maxY - y : y), r: r, b: b };
}

function decode(p, width, height) {
    var maxX = width - ICON_W, maxY = height - ICON_H;
    return { x: clamp(p.r ? maxX - p.x : p.x, maxX), y: clamp(p.b ? maxY - p.y : p.y, maxY) };
}

function valid(p) { return !!p && isFinite(p.x) && isFinite(p.y); }

function free(x, y, taken) {
    for (var i = 0; i < taken.length; i++)
        if (Math.abs(taken[i].x - x) < NEAR_X && Math.abs(taken[i].y - y) < NEAR_Y) return false;
    return true;
}

// The free spot closest to (x, y); when the area is full, one in a new column to the right
function nearest(x, y, taken, width, height) {
    var maxX = width - ICON_W, maxY = Math.max(0, height - ICON_H);
    x = clamp(x, maxX); y = clamp(y, maxY);
    if (free(x, y, taken)) return { x: x, y: y };
    var xs = [x, 0, maxX], ys = [y, 0, maxY];
    // Right next to the icons that are there, and on a fine grid in between
    taken.forEach(function (t) { xs.push(t.x - NEAR_X, t.x + NEAR_X); ys.push(t.y - NEAR_Y, t.y + NEAR_Y); });
    for (var gx = x % 16; gx <= maxX; gx += 16) xs.push(gx);
    for (var gy = y % 16; gy <= maxY; gy += 16) ys.push(gy);
    var best = null, bestD = Infinity;
    for (var i = 0; i < xs.length; i++) {
        var cx = xs[i];
        if (cx < 0 || cx > maxX || (cx - x) * (cx - x) >= bestD) continue;
        for (var j = 0; j < ys.length; j++) {
            var cy = ys[j];
            var d = (cx - x) * (cx - x) + (cy - y) * (cy - y);
            if (cy < 0 || cy > maxY || d >= bestD || !free(cx, cy, taken)) continue;
            best = { x: cx, y: cy }; bestD = d;
        }
    }
    if (best) return best;
    for (var col = Math.max(0, Math.ceil((width - ICON_W) / STEP_X)); ; col++)
        for (var row = 0; row < rows(height); row++)
            if (free(LEFT + col * STEP_X, row * STEP_Y, taken)) return { x: LEFT + col * STEP_X, y: row * STEP_Y };
}

// The first free place in the columns, from the top-left
function nextInColumns(taken, height) {
    for (var col = 0; ; col++)
        for (var row = 0; row < rows(height); row++)
            if (free(LEFT + col * STEP_X, row * STEP_Y, taken)) return { x: LEFT + col * STEP_X, y: row * STEP_Y };
}

// names: the icons, in their order. saved: name → place. wanted: where a new icon
// should appear ({ x, y }), or null. Returns name → { x, y }.
function place(names, saved, width, height, wanted) {
    var area = areaWidth(names.length, width, height);
    var spots = {}, taken = [];
    function put(name, spot) { spots[name] = spot; taken.push(spot); }
    names.forEach(function (name) {
        if (!valid(saved[name])) return;
        var want = decode(saved[name], area, height);
        put(name, nearest(want.x, want.y, taken, area, height));
    });
    names.forEach(function (name) {
        if (spots[name]) return;
        put(name, wanted ? nearest(wanted.x, wanted.y, taken, area, height) : nextInColumns(taken, height));
    });
    return spots;
}

// The icons in `moved` are dragged by (dx, dy). Returns the new saved places:
// every icon stays where it is, the moved ones at (or next to) where they were dropped.
function move(names, saved, spots, moved, dx, dy, width, height) {
    var area = areaWidth(names.length, width, height);
    var result = {}, taken = [];
    for (var key in saved) result[key] = saved[key];
    names.forEach(function (name) {
        if (moved.indexOf(name) >= 0 || !spots[name]) return;
        taken.push(spots[name]);
        if (!valid(result[name])) result[name] = encode(spots[name].x, spots[name].y, area, height);
    });
    moved.forEach(function (name) {
        if (!spots[name]) return;
        var spot = nearest(spots[name].x + dx, spots[name].y + dy, taken, area, height);
        taken.push(spot);
        result[name] = encode(spot.x, spot.y, area, height);
    });
    return result;
}

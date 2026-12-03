#!/bin/bash
# Usage: monitor.sh (focus|move) (left|down|up|right)
#
# Bound to ⌥+arrows (focus) and ⌥⇧+arrows (move). Runs AeroSpace's own
# focus/move first. When that hits the outer edge of a monitor, AeroSpace
# only finds a neighbour monitor whose centre lines up with the window, so a
# monitor that only partly overlaps (a laptop under one side of an external
# display) is missed. The fallback picks the nearest monitor in that
# direction whose edge overlaps the focused monitor at all (else the nearest
# monitor whose centre lies that way), then focuses it or moves the focused
# window there. With no monitor in that direction,
# focus wraps around all monitors and move falls back to AeroSpace's default
# (splitting the window off within its workspace).
set -euo pipefail
aerospace=/opt/homebrew/bin/aerospace
action=$1 dir=$2

case "$action" in
  focus) "$aerospace" focus --ignore-floating --boundaries all-monitors-outer-frame --boundaries-action fail "$dir" 2>/dev/null && exit 0 ;;
  move) "$aerospace" move --boundaries all-monitors-outer-frame --boundaries-action fail "$dir" 2>/dev/null && exit 0 ;;
  *) echo "usage: $0 (focus|move) (left|down|up|right)" >&2; exit 2 ;;
esac

current=$("$aerospace" list-monitors --focused --format '%{monitor-appkit-nsscreen-screens-id}')

# Prints the 1-based NSScreen index of the neighbour, or nothing.
target=$(osascript -l JavaScript - "$current" "$dir" <<'JXA'
function run(argv) {
  ObjC.import("AppKit");
  const screens = $.NSScreen.screens;
  const rect = (i) => {
    const f = screens.objectAtIndex(i).frame;
    return { x1: f.origin.x, x2: f.origin.x + f.size.width,
             y1: f.origin.y, y2: f.origin.y + f.size.height };
  };
  const cur = rect(Number(argv[0]) - 1), dir = argv[1];
  const overlap = (a1, a2, b1, b2) => Math.min(a2, b2) - Math.max(a1, b1);
  let best = null;
  for (let i = 0; i < screens.count; i++) {
    const r = rect(i);
    let gap, ov;
    // AppKit y grows upward: "down" means a lower y.
    if (dir === "down")  { gap = cur.y1 - r.y2; ov = overlap(cur.x1, cur.x2, r.x1, r.x2); }
    if (dir === "up")    { gap = r.y1 - cur.y2; ov = overlap(cur.x1, cur.x2, r.x1, r.x2); }
    if (dir === "left")  { gap = cur.x1 - r.x2; ov = overlap(cur.y1, cur.y2, r.y1, r.y2); }
    if (dir === "right") { gap = r.x1 - cur.x2; ov = overlap(cur.y1, cur.y2, r.y1, r.y2); }
    if (gap < 0 || ov <= 0) continue;
    if (!best || gap < best.gap || (gap === best.gap && ov > best.ov)) best = { i: i + 1, gap, ov };
  }
  if (best) return String(best.i);
  // No edge overlap: take the nearest monitor whose centre lies that way.
  const centre = (r) => ({ x: (r.x1 + r.x2) / 2, y: (r.y1 + r.y2) / 2 });
  const c = centre(cur);
  let near = null;
  for (let i = 0; i < screens.count; i++) {
    const o = centre(rect(i));
    const ahead = { left: c.x - o.x, right: o.x - c.x, down: c.y - o.y, up: o.y - c.y }[dir];
    if (ahead <= 0) continue;
    const dist = Math.hypot(o.x - c.x, o.y - c.y);
    if (!near || dist < near.dist) near = { i: i + 1, dist };
  }
  return near ? String(near.i) : "";
}
JXA
)

if [ -z "$target" ]; then
  case "$action" in
    focus) "$aerospace" focus --ignore-floating --boundaries all-monitors-outer-frame --boundaries-action wrap-around-all-monitors "$dir" ;;
    move) "$aerospace" move --boundaries all-monitors-outer-frame "$dir" ;;
  esac
  exit 0
fi

id=$("$aerospace" list-monitors --format '%{monitor-id} %{monitor-appkit-nsscreen-screens-id}' | awk -v t="$target" '$2 == t { print $1 }')
case "$action" in
  focus) "$aerospace" focus-monitor "$id" ;;
  move) "$aerospace" move-node-to-monitor --focus-follows-window "$id" ;;
esac

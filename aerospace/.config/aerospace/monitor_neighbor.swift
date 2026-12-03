// monitor-neighbor: prints an AeroSpace monitor pattern (the anchored,
// regex-escaped name) for the monitor next to the given one in a direction,
// or nothing. Used by monitor.sh.
//
//   monitor-neighbor <nsscreen-index> <left|down|up|right>
//
// Prefers the nearest monitor whose facing edge overlaps the given monitor
// at all; otherwise the nearest monitor whose centre lies in that direction.

import AppKit

let args = CommandLine.arguments
guard args.count == 3, let index = Int(args[1]), ["left", "down", "up", "right"].contains(args[2]) else {
  FileHandle.standardError.write("usage: monitor-neighbor <nsscreen-index> <left|down|up|right>\n".data(using: .utf8)!)
  exit(2)
}
let dir = args[2]
let screens = NSScreen.screens
guard index >= 1, index <= screens.count else { exit(1) }
let cur = screens[index - 1].frame

func overlap(_ a1: CGFloat, _ a2: CGFloat, _ b1: CGFloat, _ b2: CGFloat) -> CGFloat {
  min(a2, b2) - max(a1, b1)
}

// AppKit y grows upward: "down" means a lower y.
var best: (index: Int, gap: CGFloat, overlap: CGFloat)?
for (i, screen) in screens.enumerated() where i != index - 1 {
  let r = screen.frame
  let (gap, ov): (CGFloat, CGFloat)
  switch dir {
  case "down": (gap, ov) = (cur.minY - r.maxY, overlap(cur.minX, cur.maxX, r.minX, r.maxX))
  case "up": (gap, ov) = (r.minY - cur.maxY, overlap(cur.minX, cur.maxX, r.minX, r.maxX))
  case "left": (gap, ov) = (cur.minX - r.maxX, overlap(cur.minY, cur.maxY, r.minY, r.maxY))
  default: (gap, ov) = (r.minX - cur.maxX, overlap(cur.minY, cur.maxY, r.minY, r.maxY))
  }
  guard gap >= 0, ov > 0 else { continue }
  if best == nil || gap < best!.gap || (gap == best!.gap && ov > best!.overlap) {
    best = (i + 1, gap, ov)
  }
}
func emit(_ i: Int) -> Never {
  print("^" + NSRegularExpression.escapedPattern(for: screens[i - 1].localizedName) + "$")
  exit(0)
}

if let best { emit(best.index) }

var near: (index: Int, dist: CGFloat)?
for (i, screen) in screens.enumerated() where i != index - 1 {
  let o = screen.frame
  let ahead: CGFloat
  switch dir {
  case "left": ahead = cur.midX - o.midX
  case "right": ahead = o.midX - cur.midX
  case "down": ahead = cur.midY - o.midY
  default: ahead = o.midY - cur.midY
  }
  guard ahead > 0 else { continue }
  let dist = hypot(o.midX - cur.midX, o.midY - cur.midY)
  if near == nil || dist < near!.dist { near = (i + 1, dist) }
}
if let near { emit(near.index) }

#!/bin/bash
# Usage: monitor.sh (focus|move) (left|down|up|right)
#
# Bound to ⌥+arrows (focus) and ⌥⇧+arrows (move). Runs AeroSpace's own
# focus/move first. When that hits the outer edge of a monitor, AeroSpace
# only finds a neighbour monitor whose centre lines up with the window, so a
# monitor that only partly overlaps (a laptop under one side of an external
# display) is missed. The fallback picks the nearest monitor in that
# direction whose edge overlaps the focused monitor at all (else the nearest
# monitor whose centre lies that way; see monitor_neighbor.swift), then
# focuses it or moves the focused window there. With no monitor in that direction,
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

# AeroSpace monitor pattern for the neighbour, or nothing
# (monitor_neighbor.swift, built to ~/.local/bin by the module hook).
target=$("$HOME/.local/bin/monitor-neighbor" "$current" "$dir")

if [ -z "$target" ]; then
  case "$action" in
    focus) "$aerospace" focus --ignore-floating --boundaries all-monitors-outer-frame --boundaries-action wrap-around-all-monitors "$dir" ;;
    move) "$aerospace" move --boundaries all-monitors-outer-frame "$dir" ;;
  esac
  exit 0
fi

case "$action" in
  focus) "$aerospace" focus-monitor "$target" ;;
  move) "$aerospace" move-node-to-monitor --focus-follows-window "$target" ;;
esac

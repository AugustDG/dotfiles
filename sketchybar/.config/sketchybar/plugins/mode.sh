#!/bin/bash
# Shows the AeroSpace binding mode (resize, join, exit) while one is active.
mode=$(/opt/homebrew/bin/aerospace list-modes --current)
if [ "$mode" = main ]; then
  sketchybar --set "$NAME" drawing=off
else
  sketchybar --set "$NAME" drawing=on label="$mode"
fi

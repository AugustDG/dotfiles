#!/bin/bash
# Battery charge; hidden on Macs without a battery.
info=$(pmset -g batt)
pct=$(grep -Eo '[0-9]+%' <<<"$info" | head -1 | tr -d %)
if [ -z "$pct" ]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

if grep -q 'AC Power' <<<"$info"; then
  icon=󰂄
elif [ "$pct" -ge 80 ]; then
  icon=󰁹
elif [ "$pct" -ge 50 ]; then
  icon=󰂀
elif [ "$pct" -ge 20 ]; then
  icon=󰁼
else
  icon=󰂃
fi

color=0xffffffff
[ "$pct" -lt 20 ] && ! grep -q 'AC Power' <<<"$info" && color=0xffff5555

sketchybar --set "$NAME" drawing=on icon="$icon" icon.color=$color label="$pct%"

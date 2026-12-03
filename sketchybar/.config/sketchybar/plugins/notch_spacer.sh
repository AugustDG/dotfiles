#!/bin/bash
# On the display with a notch the privacy dot sits further from the corner,
# so this item adds room there. That display is the one whose bar is taller
# (notch_display_height). Retries while SketchyBar is still loading.
for _ in 1 2 3 4 5; do
  rects=$(sketchybar --query privacy_spacer 2>/dev/null)
  [ -n "$rects" ] && break
  sleep 1
done

display=$(/opt/homebrew/bin/jq -r '.bounding_rects | to_entries
  | (map(.value.size[1]) | max) as $max | (map(.value.size[1]) | min) as $min
  | if $max > $min then map(select(.value.size[1] == $max) | .key | ltrimstr("display-")) | join(",") else "" end' \
  <<<"$rects" 2>/dev/null)

if [ -n "$display" ]; then
  sketchybar --set "$NAME" drawing=on display="$display"
else
  sketchybar --set "$NAME" drawing=off
fi

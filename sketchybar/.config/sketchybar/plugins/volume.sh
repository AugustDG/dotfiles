#!/bin/bash
# Output volume; SketchyBar passes the new level in $INFO on volume_change.
if [ "$SENDER" = volume_change ]; then
  vol=$INFO
else
  vol=$(osascript -e 'output volume of (get volume settings)')
fi

case "$vol" in
  '' | missing*) exit 0 ;;
esac

if [ "$vol" -eq 0 ]; then
  icon=󰝟
elif [ "$vol" -lt 34 ]; then
  icon=󰕿
elif [ "$vol" -lt 67 ]; then
  icon=󰖀
else
  icon=󰕾
fi

sketchybar --set "$NAME" icon="$icon" label="$vol%"

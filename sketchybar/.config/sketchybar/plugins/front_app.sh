#!/bin/bash
# Name of the focused app; SketchyBar passes it in $INFO.
if [ "$SENDER" = front_app_switched ]; then
  sketchybar --set "$NAME" label="$INFO"
fi

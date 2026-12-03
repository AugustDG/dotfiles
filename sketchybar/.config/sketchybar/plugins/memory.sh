#!/bin/bash
# Memory in use, from the system-wide free percentage.
free=$(memory_pressure | awk -F': ' '/free percentage/ { gsub("%", "", $2); print $2 }')
sketchybar --set "$NAME" label="$((100 - free))%"

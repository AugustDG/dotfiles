#!/bin/bash
# Wi-Fi IP address, like i3status's "W:" block. macOS hides the network
# name from apps without Location access, so the IP is shown instead.
ip=$(ipconfig getifaddr en0 2>/dev/null)
if [ -n "$ip" ]; then
  sketchybar --set "$NAME" icon=󰖩 icon.color=0xffffffff label="$ip"
else
  sketchybar --set "$NAME" icon=󰖪 icon.color=0xff888888 label="down"
fi

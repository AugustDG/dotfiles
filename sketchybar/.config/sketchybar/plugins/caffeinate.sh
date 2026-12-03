#!/bin/bash
# Keep awake: clicking toggles a `caffeinate -di` that stops the display and
# the Mac from sleeping while idle. Bright cup when on, dim when off.

pidfile="$HOME/.cache/sketchybar/caffeinate.pid"

running() {
  [ -f "$pidfile" ] && [ "$(ps -p "$(cat "$pidfile")" -o comm= 2>/dev/null)" = /usr/bin/caffeinate ]
}

if [ "$SENDER" = mouse.clicked ]; then
  if running; then
    kill "$(cat "$pidfile")"
    rm -f "$pidfile"
  else
    mkdir -p "$(dirname "$pidfile")"
    nohup /usr/bin/caffeinate -di >/dev/null 2>&1 &
    echo $! >"$pidfile"
  fi
fi

if running; then
  sketchybar --set "$NAME" icon=󰅶 icon.color=0xffffffff
else
  sketchybar --set "$NAME" icon=󰛊 icon.color=0xff888888
fi

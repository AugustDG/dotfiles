#!/bin/bash
# Clock: "Thu 3 Dec 12:27" in the bar. Clicking opens a small calendar: the
# time to the second, the full date and week number, and this month's grid
# with today in brackets. While it is open the item updates every second.
#
# The calendar is built ahead of time and rebuilt when the day changes, and
# whether it is open lives in a file, so a click is a single SketchyBar call.

item=clock
cache="$HOME/.cache/sketchybar"
open_file="$cache/clock.open"
built_file="$cache/clock.built"
FG=0xffffffff
DIM=0xff888888
FONT="JetBrainsMono Nerd Font"
WIDTH=200

# One label per popup row. Text rows are centred; grid rows are left-aligned
# with a fixed indent, since centring ignores trailing spaces and would
# shift the short weeks.
GRID_INDENT=$(((WIDTH - 22 * 72 / 10) / 2))
add_row() {
  local name="$item.cal.$1" text=$2 color=$3 font=${4:-"$FONT:Medium:12.0"} align=center pad=0
  if [ "$5" = grid ]; then align=left pad=$GRID_INDENT; fi
  rows+=(--add item "$name" popup.$item
    --set "$name" icon.drawing=off label="$text" label.color=$color label.font="$font"
    label.align=$align label.width=$((WIDTH - pad)) label.padding_left=$pad label.padding_right=0)
}

# Week rows, Monday first. Cells are two digits wide with one separator
# between them; the separators around today become brackets.
month_rows() {
  local y m today first days d=1 r=0 line cell sep is_today was_today
  read -r y m today < <(date '+%Y %m %-d')
  first=$(date -j -f %Y-%m-%d "$y-$m-01" +%u)
  days=$(date -j -v+1m -v-1d -f %Y-%m-%d "$y-$m-01" +%-d)
  add_row hdr " Mo Tu We Th Fr Sa Su " $DIM "" grid
  while [ $d -le "$days" ]; do
    r=$((r + 1)) line="" was_today=0
    for col in 1 2 3 4 5 6 7; do
      is_today=0
      if { [ $r -eq 1 ] && [ $col -lt "$first" ]; } || [ $d -gt "$days" ]; then
        cell="  "
      else
        cell=$(printf '%2d' $d)
        [ $d -eq "$today" ] && is_today=1
        d=$((d + 1))
      fi
      if [ $is_today = 1 ]; then sep="["; elif [ $was_today = 1 ]; then sep="]"; else sep=" "; fi
      line+="$sep$cell"
      was_today=$is_today
    done
    if [ $was_today = 1 ]; then line+="]"; else line+=" "; fi
    add_row "w$r" "$line" $FG "" grid
  done
}

build() {
  rows=()
  add_row time "$(date +%H:%M:%S)" $FG "$FONT:Bold:22.0"
  add_row date "$(date '+%A, %-d %B · W%V')" $DIM
  month_rows
  sketchybar --remove "/$item\.cal\..*/" >/dev/null 2>&1
  sketchybar "${rows[@]}"
  mkdir -p "$cache"
  date +%F >"$built_file"
}

open() {
  touch "$open_file"
  sketchybar --set $item.cal.time label="$(date +%H:%M:%S)" \
    --set $item popup.drawing=on update_freq=1
}

close() {
  rm -f "$open_file"
  sketchybar --set $item popup.drawing=off update_freq=30
}

case "$SENDER" in
  mouse.clicked)
    if [ -f "$open_file" ]; then close; else open; fi
    exit 0
    ;;
  mouse.exited.global) close; exit 0 ;;
  forced) rm -f "$open_file" "$built_file" ;;
esac

[ "$(cat "$built_file" 2>/dev/null)" = "$(date +%F)" ] || build
sketchybar --set $item label="$(date '+%a %-d %b %H:%M')" \
  --set $item.cal.time label="$(date +%H:%M:%S)"

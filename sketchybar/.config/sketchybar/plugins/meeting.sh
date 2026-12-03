#!/bin/bash
# Next meeting, from ~/.cache/sketchybar/meetings.tsv (written by the
# next-meeting helper). The bar shows "Standup, 12min", or "Standup, now"
# while it runs, and hides when nothing is left today. Turns orange five
# minutes before. Clicking lists the rest of today; rows with a call link
# open it.

file="$HOME/.cache/sketchybar/meetings.tsv"
item=meeting
SOON=0xffff9900

source "$HOME/.config/sketchybar/plugins/menu.sh"

case "$SENDER" in
  mouse.clicked) sketchybar --set $item popup.drawing=toggle; exit 0 ;;
  mouse.exited.global) sketchybar --set $item popup.drawing=off; exit 0 ;;
esac

# "1h 5min" or "12min"
span() {
  local m=$(($1 / 60))
  if [ $m -ge 60 ]; then echo "$((m / 60))h $((m % 60))min"; else echo "${m}min"; fi
}

now=$(date +%s)
label="" color=$ON
while IFS=$'\t' read -r start end title url; do
  [ -z "$start" ] || [ "$end" -le "$now" ] && continue
  short=$title
  [ ${#short} -gt 18 ] && short="${short:0:17}…"
  if [ -z "$label" ]; then
    if [ "$start" -le "$now" ]; then
      label="$short, now" color=$SOON
    else
      label="$short, $(span $((start - now + 59)))"
      [ $((start - now)) -le 300 ] && color=$SOON
    fi
  fi
  icon=󰃰 cmd=""
  if [ -n "$url" ]; then
    icon=󰕧 cmd="sketchybar --set $item popup.drawing=off; open '$url'"
  fi
  row $icon "$(date -r "$start" +%H:%M)  $title" "$cmd" "$([ "$start" -le "$now" ] && echo $SOON)"
done <"$file" 2>/dev/null

if [ -z "$label" ]; then
  rows+=(--set $item drawing=off popup.drawing=off)
else
  rows+=(--set $item drawing=on icon.color=$color label="$label" label.color=$color)
fi
menu_apply

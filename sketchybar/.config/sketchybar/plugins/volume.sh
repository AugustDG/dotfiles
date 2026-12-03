#!/bin/bash
# Output volume; SketchyBar passes the new level in $INFO on volume_change.
# Clicking opens a menu of output devices.
#
#   volume.sh use <uid>  switch output to that device and close the menu

sas=/opt/homebrew/bin/SwitchAudioSource
jq=/opt/homebrew/bin/jq
self="$HOME/.config/sketchybar/plugins/volume.sh"
item=volume

source "$HOME/.config/sketchybar/plugins/menu.sh"

show_volume() {
  local vol=$1 icon
  [ -z "$vol" ] && vol=$(osascript -e 'output volume of (get volume settings)')
  case "$vol" in
    '' | missing*) return ;;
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
  sketchybar --set $item icon="$icon" label="$vol%"
}

# Rows for each output device; same-named devices (e.g. two displays of one
# model) get a number.
build_menu() {
  local current name uid icon n
  current=$("$sas" -c -t output -f json | "$jq" -r .uid)
  heading "Output"
  while IFS=$'\t' read -r name uid n; do
    [ "$n" -gt 1 ] && name="$name ($n)"
    if [ "$uid" = "$current" ]; then
      row 󰄲 "$name" ""
    else
      row 󰄱 "$name" "$self use '$uid'"
    fi
  done < <("$sas" -a -t output -f json | "$jq" -rs '
      group_by(.name) | map(to_entries | map(.value + {n: (.key + 1)})) | flatten
      | .[] | [.name, .uid, .n] | map(tostring) | @tsv')
  menu_apply
}

if [ "$1" = use ]; then
  sketchybar --set $item popup.drawing=off
  "$sas" -t output -u "$2" >/dev/null
  show_volume
  exit 0
fi

case "$SENDER" in
  mouse.clicked)
    build_menu
    sketchybar --set $item popup.drawing=toggle
    ;;
  mouse.exited.global) sketchybar --set $item popup.drawing=off ;;
  volume_change) show_volume "$INFO" ;;
  *) show_volume ;;
esac

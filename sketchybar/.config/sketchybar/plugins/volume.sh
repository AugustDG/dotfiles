#!/bin/bash
# Output volume; SketchyBar passes the new level in $INFO on volume_change.
# Clicking opens a menu of output devices. The menu is built ahead of time
# and rebuilt only when the devices or the current output change, so a
# click just shows it.
#
#   volume.sh use <uid>  switch output to that device and close the menu

sas=/opt/homebrew/bin/SwitchAudioSource
jq=/opt/homebrew/bin/jq
self="$HOME/.config/sketchybar/plugins/volume.sh"
item=volume
sigfile="$HOME/.cache/sketchybar/audio-devices"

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
# model) get a number. Skipped when nothing changed since the last build.
build_menu() {
  local current devices name uid n
  current=$("$sas" -c -t output -f json | "$jq" -r .uid)
  devices=$("$sas" -a -t output -f json | "$jq" -rs '
      group_by(.name) | map(to_entries | map(.value + {n: (.key + 1)})) | flatten
      | .[] | [.name, .uid, .n] | map(tostring) | @tsv')
  if [ "$current"$'\n'"$devices" = "$(cat "$sigfile" 2>/dev/null)" ]; then
    return
  fi
  heading "Output"
  while IFS=$'\t' read -r name uid n; do
    [ "$n" -gt 1 ] && name="$name ($n)"
    if [ "$uid" = "$current" ]; then
      row 󰄲 "$name" ""
    else
      row 󰄱 "$name" "$self use '$uid'"
    fi
  done <<<"$devices"
  menu_apply
  mkdir -p "$(dirname "$sigfile")"
  printf '%s\n%s' "$current" "$devices" >"$sigfile"
}

if [ "$1" = use ]; then
  sketchybar --set $item popup.drawing=off
  "$sas" -t output -u "$2" >/dev/null
  show_volume
  build_menu
  exit 0
fi

case "$SENDER" in
  mouse.clicked)
    sketchybar --set $item popup.drawing=toggle
    build_menu
    ;;
  mouse.exited.global) sketchybar --set $item popup.drawing=off ;;
  volume_change)
    show_volume "$INFO"
    build_menu
    ;;
  *)
    rm -f "$sigfile"
    show_volume
    build_menu
    ;;
esac

#!/bin/bash
# Shows each AeroSpace workspace that is visible or holds windows, on the
# display it belongs to, coloured like i3: focused, visible on another
# monitor, or in the background.
aerospace=/opt/homebrew/bin/aerospace

# AeroSpace numbers monitors left to right; map that order onto
# SketchyBar's display ids by sorting its displays the same way.
display_of=()
while read -r rank id; do
  display_of[$rank]=$id
done < <(sketchybar --query displays | /opt/homebrew/bin/jq -r 'sort_by(.frame.x, .frame.y) | to_entries[] | "\(.key + 1) \(.value["arrangement-id"])"')

occupied=" $("$aerospace" list-windows --all --format '%{workspace}' | sort -u | tr '\n' ' ') "
args=()

while read -r ws monitor visible focused; do
  case "$ws" in
    1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10) ;;
    *) continue ;;
  esac
  if [ "$focused" = true ]; then
    colors=(background.color=0xff285577 background.border_color=0xff4c7899 icon.color=0xffffffff)
  elif [ "$visible" = true ]; then
    colors=(background.color=0xff5f676a background.border_color=0xff333333 icon.color=0xffffffff)
  elif [[ "$occupied" == *" $ws "* ]]; then
    colors=(background.color=0xff222222 background.border_color=0xff333333 icon.color=0xff888888)
  else
    args+=(--set "space.$ws" drawing=off)
    continue
  fi
  args+=(--set "space.$ws" drawing=on display="${display_of[$monitor]}" "${colors[@]}")
done < <("$aerospace" list-workspaces --all --format '%{workspace} %{monitor-id} %{workspace-is-visible} %{workspace-is-focused}')

sketchybar "${args[@]}"

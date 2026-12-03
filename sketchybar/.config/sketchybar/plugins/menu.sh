# Popup menu rows, sourced by plugins that have a menu. Set `item` first.
#
#   row ICON TEXT [COMMAND] [COLOR]   add a row; clicking it runs COMMAND
#   heading TEXT                      add a dimmed section title
#   menu_apply                        replace the item's old rows with these
#
# JetBrains Mono is monospaced, so menu_apply gives every row the width of
# the longest one, which keeps text from being clipped. Anything else added
# to `rows` (e.g. `--set "$item" label=...`) is sent in the same call.

ON=0xffffffff
OFF=0xff888888

row_n=0
max_len=0
rows=()
names=()

row() {
  local icon=$1 text=$2 cmd=$3 color=${4:-$ON}
  row_n=$((row_n + 1))
  local name="$item.row.$row_n"
  names+=("$name")
  [ ${#text} -gt $max_len ] && max_len=${#text}
  rows+=(--add item "$name" popup.$item
    --set "$name" icon="$icon" icon.color=$color icon.width=22
    icon.padding_left=12 icon.padding_right=0
    label="$text" label.color=$color label.padding_left=4 label.padding_right=12)
  [ -n "$cmd" ] && rows+=(click_script="$cmd")
}

heading() {
  row "" "$1" "" $OFF
}

menu_apply() {
  local width=$((12 + 22 + 4 + max_len * 72 / 10 + 12 + 8)) name
  for name in "${names[@]}"; do rows+=(--set "$name" width=$width); done
  sketchybar --remove "/$item\.row\..*/" >/dev/null 2>&1
  [ ${#rows[@]} -gt 0 ] && sketchybar "${rows[@]}"
}

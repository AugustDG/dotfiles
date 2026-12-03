#!/bin/bash
# Called by on-window-detected. Joins the new window with the window it
# opened next to, inside a container of the opposite orientation, so tiles
# alternate between side-by-side and stacked splits (dwindle). The first two
# tiled windows on a workspace stay side by side; floating windows and new
# windows in a tabbed (accordion) group are left alone.
set -euo pipefail
aerospace=/opt/homebrew/bin/aerospace
id=${AEROSPACE_WINDOW_ID:?}

read -r ws layout < <("$aerospace" list-windows --all --format '%{window-id} %{workspace} %{window-layout}' | awk -v id="$id" '$1 == id { print $2, $3 }')

case "$layout" in
  h_tiles) dir=left ;;
  v_tiles) dir=up ;;
  *) exit 0 ;;
esac

tiled=$("$aerospace" list-windows --workspace "$ws" --format '%{window-layout}' | grep -vc floating || true)
[ "$tiled" -gt 2 ] || exit 0

"$aerospace" join-with --window-id "$id" "$dir"

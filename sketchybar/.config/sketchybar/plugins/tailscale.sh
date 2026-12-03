#!/bin/bash
# Tailscale item: icon and tailnet (plus exit node) in the bar; clicking it
# opens a menu to connect/disconnect, toggle settings, pick an exit node,
# switch account, or open the admin console.
#
#   tailscale.sh            refresh the item (SketchyBar calls this)
#   tailscale.sh do <args>  run `tailscale <args>`, then refresh and close the menu
#   tailscale.sh copy-ip    copy this Mac's Tailscale IPv4 address

ts=/usr/local/bin/tailscale
jq=/opt/homebrew/bin/jq
self="$HOME/.config/sketchybar/plugins/tailscale.sh"
item=tailscale

ON=0xffffffff
OFF=0xff888888

status() { "$ts" status --json 2>/dev/null; }
prefs() { "$ts" debug prefs 2>/dev/null; }

refresh_item() {
  local st state tailnet exit
  st=$(status)
  state=$("$jq" -r '.BackendState // "NoState"' <<<"$st")
  if [ "$state" = Running ]; then
    tailnet=$("$jq" -r '.CurrentTailnet.Name // ""' <<<"$st")
    exit=$("$jq" -r '[.Peer[]? | select(.ExitNode) | .HostName][0] // ""' <<<"$st")
    label=$tailnet
    [ -n "$exit" ] && label="$tailnet → $exit"
    sketchybar --set "$item" icon.color=$ON label="$label"
  else
    sketchybar --set "$item" icon.color=$OFF label="off"
  fi
}

# Menu rows: `row ICON TEXT [COMMAND] [COLOR]`; `heading TEXT` for section
# titles. JetBrains Mono is monospaced, so every row is given the width of
# the longest one, which keeps text from being clipped.
DIM=0xff888888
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
  row "" "$1" "" $DIM
}

toggle_row() {
  local text=$1 flag=$2 enabled=$3
  if [ "$enabled" = true ]; then
    row 󰄲 "$text" "$self do set --$flag=false"
  else
    row 󰄱 "$text" "$self do set --$flag=true"
  fi
}

build_menu() {
  local st pr state
  st=$(status)
  pr=$(prefs)
  state=$("$jq" -r '.BackendState // "NoState"' <<<"$st")

  if [ "$state" = Running ]; then
    local tailnet ip
    tailnet=$("$jq" -r '.CurrentTailnet.Name // ""' <<<"$st")
    ip=$("$jq" -r '.Self.TailscaleIPs[0] // ""' <<<"$st")
    heading "Connected to $tailnet"
    row 󰆏 "$ip" "$self copy-ip"
    row 󰅙 "Disconnect" "$self do down"

    heading "Settings"
    toggle_row "Use Tailscale subnets" accept-routes "$("$jq" -r '.RouteAll' <<<"$pr")"
    toggle_row "Use Tailscale DNS" accept-dns "$("$jq" -r '.CorpDNS' <<<"$pr")"
    toggle_row "Block incoming connections" shields-up "$("$jq" -r '.ShieldsUp' <<<"$pr")"

    heading "Exit node"
    local current
    current=$("$jq" -r '.ExitNodeID // ""' <<<"$pr")
    if [ -z "$current" ]; then
      row 󰄲 "None" ""
    else
      row 󰄱 "None" "$self do set --exit-node="
    fi
    while IFS=$'\t' read -r name ip active online; do
      [ -z "$name" ] && continue
      local mark=󰄱 color=$ON
      [ "$active" = true ] && mark=󰄲
      [ "$online" = true ] || color=$OFF
      row $mark "$name" "$self do set --exit-node=$ip" "$color"
    done < <("$jq" -r '.Peer[]? | select(.ExitNodeOption) | [.HostName, .TailscaleIPs[0], .ExitNode, .Online] | @tsv' <<<"$st")
    if [ -n "$current" ]; then
      toggle_row "Allow local network access" exit-node-allow-lan-access "$("$jq" -r '.ExitNodeAllowLANAccess' <<<"$pr")"
    fi
  else
    heading "Disconnected"
    row 󰌘 "Connect" "$self do up"
  fi

  heading "Account"
  while read -r id tailnet account; do
    case "$account" in
      *'*') row 󰄲 "$tailnet" "" ;;
      *) row 󰄱 "$tailnet" "$self do switch $id" ;;
    esac
  done < <("$ts" switch --list 2>/dev/null | tail -n +2)

  row 󰖟 "Admin console" "open https://login.tailscale.com/admin; sketchybar --set $item popup.drawing=off"

  sketchybar --remove "/$item\.row\..*/" >/dev/null 2>&1
  local width=$((12 + 22 + 4 + max_len * 72 / 10 + 12 + 8))
  for name in "${names[@]}"; do rows+=(--set "$name" width=$width); done
  sketchybar "${rows[@]}" --set "$item" popup.drawing=on
}

case "$1" in
  do)
    shift
    "$ts" "$@" >/dev/null 2>&1
    sketchybar --set "$item" popup.drawing=off
    refresh_item
    exit 0
    ;;
  copy-ip)
    "$ts" ip -4 | tr -d '\n' | pbcopy
    sketchybar --set "$item" popup.drawing=off
    exit 0
    ;;
esac

case "$SENDER" in
  mouse.clicked)
    if [ "$(sketchybar --query "$item" | "$jq" -r '.popup.drawing')" = on ]; then
      sketchybar --set "$item" popup.drawing=off
    else
      build_menu
    fi
    ;;
  mouse.exited.global)
    sketchybar --set "$item" popup.drawing=off
    ;;
  *)
    refresh_item
    ;;
esac

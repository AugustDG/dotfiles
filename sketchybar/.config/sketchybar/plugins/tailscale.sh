#!/bin/bash
# Tailscale item: icon and tailnet (plus exit node) in the bar; clicking it
# opens a menu to connect/disconnect, toggle settings, pick an exit node,
# switch account, or open the admin console.
#
# The menu is rebuilt in the background (every update_freq, on wake, and
# after each action), so a click only shows or hides it.
#
#   tailscale.sh            refresh the item and its menu (SketchyBar calls this)
#   tailscale.sh do <args>  run `tailscale <args>`, close the menu, refresh
#   tailscale.sh copy-ip    copy this Mac's Tailscale IPv4 address

ts=/usr/local/bin/tailscale
jq=/opt/homebrew/bin/jq
self="$HOME/.config/sketchybar/plugins/tailscale.sh"
item=tailscale

ON=0xffffffff
OFF=0xff888888

# Menu rows: `row ICON TEXT [COMMAND] [COLOR]`; `heading TEXT` for section
# titles. JetBrains Mono is monospaced, so every row is given the width of
# the longest one, which keeps text from being clipped.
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
toggle_row() {
  local text=$1 flag=$2 enabled=$3
  if [ "$enabled" = true ]; then
    row 󰄲 "$text" "$self do set --$flag=false"
  else
    row 󰄱 "$text" "$self do set --$flag=true"
  fi
}

refresh() {
  local tmp
  tmp=$(mktemp -d)
  "$ts" status --json >"$tmp/status" 2>/dev/null &
  "$ts" debug prefs >"$tmp/prefs" 2>/dev/null &
  "$ts" switch --list >"$tmp/accounts" 2>/dev/null &
  wait

  local state tailnet ip exit_name
  IFS=$'\t' read -r state tailnet ip exit_name < <("$jq" -r '[
      .BackendState // "NoState",
      .CurrentTailnet.Name // "",
      .Self.TailscaleIPs[0] // "",
      ([.Peer[]? | select(.ExitNode) | .HostName][0] // "")
    ] | @tsv' "$tmp/status")

  local route_all corp_dns shields exit_id lan
  IFS=$'\t' read -r route_all corp_dns shields exit_id lan < <("$jq" -r '[
      .RouteAll, .CorpDNS, .ShieldsUp, (.ExitNodeID // ""), .ExitNodeAllowLANAccess
    ] | map(tostring) | @tsv' "$tmp/prefs")

  if [ "$state" = Running ]; then
    local label=$tailnet
    [ -n "$exit_name" ] && label="$tailnet → $exit_name"
    rows+=(--set "$item" icon.color=$ON label="$label")

    heading "Connected to $tailnet"
    row 󰆏 "$ip" "$self copy-ip"
    row 󰅙 "Disconnect" "$self do down"

    heading "Settings"
    toggle_row "Use Tailscale subnets" accept-routes "$route_all"
    toggle_row "Use Tailscale DNS" accept-dns "$corp_dns"
    toggle_row "Block incoming connections" shields-up "$shields"

    heading "Exit node"
    if [ -z "$exit_id" ]; then
      row 󰄲 "None" ""
    else
      row 󰄱 "None" "$self do set --exit-node="
    fi
    local name node_ip active online mark color
    while IFS=$'\t' read -r name node_ip active online; do
      [ -z "$name" ] && continue
      mark=󰄱 color=$ON
      [ "$active" = true ] && mark=󰄲
      [ "$online" = true ] || color=$OFF
      row "$mark" "$name" "$self do set --exit-node=$node_ip" "$color"
    done < <("$jq" -r '.Peer[]? | select(.ExitNodeOption) | [.HostName, .TailscaleIPs[0], .ExitNode, .Online] | map(tostring) | @tsv' "$tmp/status")
    [ -n "$exit_id" ] && toggle_row "Allow local network access" exit-node-allow-lan-access "$lan"
  else
    rows+=(--set "$item" icon.color=$OFF label="off")
    heading "Disconnected"
    row 󰌘 "Connect" "$self do up"
  fi

  heading "Account"
  local id account
  while read -r id tailnet account; do
    case "$account" in
      *'*') row 󰄲 "$tailnet" "" ;;
      *) row 󰄱 "$tailnet" "$self do switch $id" ;;
    esac
  done < <(tail -n +2 "$tmp/accounts")

  row 󰖟 "Admin console" "sketchybar --set $item popup.drawing=off; open https://login.tailscale.com/admin"
  rm -rf "$tmp"

  local width=$((12 + 22 + 4 + max_len * 72 / 10 + 12 + 8))
  for name in "${names[@]}"; do rows+=(--set "$name" width=$width); done
  sketchybar --remove "/$item\.row\..*/" >/dev/null 2>&1
  sketchybar "${rows[@]}"
}

case "$1" in
  do)
    shift
    sketchybar --set "$item" popup.drawing=off
    "$ts" "$@" >/dev/null 2>&1
    refresh
    exit 0
    ;;
  copy-ip)
    sketchybar --set "$item" popup.drawing=off
    "$ts" ip -4 | tr -d '\n' | pbcopy
    exit 0
    ;;
esac

case "$SENDER" in
  mouse.clicked) sketchybar --set "$item" popup.drawing=toggle ;;
  mouse.exited.global) sketchybar --set "$item" popup.drawing=off ;;
  *) refresh ;;
esac

#!/bin/bash
# Tailscale item: an icon in the bar, in the current account's colour (dim
# when disconnected), plus the exit node's name when one is on. Clicking it opens a menu to connect/disconnect,
# toggle settings, pick an exit node, switch account, or open the admin
# console.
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

source "$HOME/.config/sketchybar/plugins/menu.sh"

# Each account gets a colour from a hash of its tailnet name, so the same
# account always has the same one.
PALETTE=(0xff5fafff 0xff87d787 0xffffaf5f 0xffd787d7 0xff5fd7d7 0xffffd75f 0xffff8787 0xffaf87ff)
color_of() {
  local h
  h=$(printf %s "$1" | cksum | cut -d' ' -f1)
  echo "${PALETTE[$((h % ${#PALETTE[@]}))]}"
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
    if [ -n "$exit_name" ]; then
      rows+=(--set "$item" icon.color="$(color_of "$tailnet")" label="→ $exit_name" label.drawing=on)
    else
      rows+=(--set "$item" icon.color="$(color_of "$tailnet")" label.drawing=off)
    fi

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
    rows+=(--set "$item" icon.color=$OFF label.drawing=off)
    heading "Disconnected"
    row 󰌘 "Connect" "$self do up"
  fi

  heading "Account"
  local id account
  while read -r id tailnet account; do
    case "$account" in
      *'*') row 󰄲 "$tailnet" "" "$(color_of "$tailnet")" ;;
      *) row 󰄱 "$tailnet" "$self do switch $id" "$(color_of "$tailnet")" ;;
    esac
  done < <(tail -n +2 "$tmp/accounts")

  row 󰖟 "Admin console" "sketchybar --set $item popup.drawing=off; open https://login.tailscale.com/admin"
  rm -rf "$tmp"

  menu_apply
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

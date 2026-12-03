#!/bin/bash
# Keeps the rightmost items clear of the camera/microphone privacy dot that
# macOS draws in the top-right corner of the built-in display. Shows this
# empty item only on the built-in display, found by matching its frame
# between AppKit and SketchyBar.
builtin=$(osascript -l JavaScript -e '
ObjC.import("AppKit");
const s = $.NSScreen.screens;
let out = "";
for (let i = 0; i < s.count; i++) {
  const sc = s.objectAtIndex(i);
  if (ObjC.unwrap(sc.localizedName).startsWith("Built-in")) {
    out = sc.frame.origin.x + " " + sc.frame.size.width;
  }
}
out;')

if [ -z "$builtin" ]; then
  sketchybar --set "$NAME" drawing=off
  exit 0
fi

# While SketchyBar loads its config it can't answer queries yet, so retry.
read -r x w <<<"$builtin"
for _ in 1 2 3 4 5; do
  display=$(sketchybar --query displays 2>/dev/null | /opt/homebrew/bin/jq -r --argjson x "$x" --argjson w "$w" \
    'map(select(.frame.x == $x and .frame.w == $w))[0]["arrangement-id"] // empty' 2>/dev/null)
  [ -n "$display" ] && break
  sleep 1
done

if [ -n "$display" ]; then
  sketchybar --set "$NAME" drawing=on display="$display"
else
  sketchybar --set "$NAME" drawing=off
fi

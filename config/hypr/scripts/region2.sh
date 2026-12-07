#!/usr/bin/env bash
set -u

STATE="/tmp/hypr-region-corner1"
APP=region2

pos() { hyprctl cursorpos | tr -d ' ' | tr ',' ' '; }

if [ ! -f "$STATE" ]; then
    read -r x y <<<"$(pos)"
    printf '%s %s\n' "$x" "$y" > "$STATE"
    notify-send "Region capture" "First corner set ($x,$y). Move the cursor, then press the key again." -t 2000 -a "$APP"
    exit 0
fi

read -r x1 y1 < "$STATE"
read -r x2 y2 <<<"$(pos)"
rm -f "$STATE"

if (( x1 > x2 )); then t=$x1; x1=$x2; x2=$t; fi
if (( y1 > y2 )); then t=$y1; y1=$y2; y2=$t; fi
w=$((x2 - x1))
h=$((y2 - y1))
if (( w < 1 || h < 1 )); then
    notify-send "Region capture" "Selection too small, cancelled." -t 2000 -a "$APP"
    exit 1
fi

hyprscreenshot -r "${x1},${y1} ${w}x${h}" --action copy,save -n \
  || { notify-send "Region capture" "hyprscreenshot failed" -t 2000 -a "$APP"; exit 1; }

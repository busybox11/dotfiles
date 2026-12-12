#!/usr/bin/env bash
set -euo pipefail

mode="${1:-area}"

focused_monitor() {
  hyprctl -j monitors | python3 -c 'import json,sys; print(next(m["name"] for m in json.load(sys.stdin) if m["focused"]))'
}

active_region() {
  hyprctl -j activewindow | python3 -c '
import json,sys
w=json.load(sys.stdin)
print("%d,%d %dx%d" % (w["at"][0], w["at"][1], w["size"][0], w["size"][1]))
'
}

case "$mode" in
  area)
    saved="$(hyprscreenshot -n)"
    if [[ -n "$saved" && -f "$saved" ]]; then
      if ! cmp -s "$saved" <(wl-paste -t image/png 2>/dev/null); then
        wl-copy -t image/png < "$saved"
      fi
      printf '%s\n' "$saved"
    fi
    ;;
  output)
    exec hyprscreenshot -m "$(focused_monitor)" --action copy,save -n
    ;;
  active)
    exec hyprscreenshot -r "$(active_region)" --action copy,save -n
    ;;
  *)
    echo "usage: $0 area|output|active" >&2
    exit 1
    ;;
esac

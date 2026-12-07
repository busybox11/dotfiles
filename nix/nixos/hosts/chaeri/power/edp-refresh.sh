set -u

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  exit 0
fi

apply_refresh() {
  [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0

  local monitors_json
  monitors_json=$(hyprctl monitors -j 2>/dev/null || true)
  [ -n "$monitors_json" ] || return 0

  local has_edp
  has_edp=$(printf '%s' "$monitors_json" | jq -r 'any(.[]; .description == "Samsung Display Corp. ATNA60HR07-0")' 2>/dev/null || echo "false")
  [ "$has_edp" = "true" ] || return 0

  local has_aoc
  has_aoc=$(printf '%s' "$monitors_json" | jq -r 'any(.[]; .description == "AOC CU34G2XP 1Q1Q7HA012666")' 2>/dev/null || echo "false")

  local scale want_hz
  if [ "$has_aoc" = "true" ]; then
    scale="1.3333"
    want_hz="120"
  else
    scale="1.2"
    local ac profile
    ac=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
    profile=$(cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo balanced)
    if [ "$ac" != "1" ] && [ "$profile" = "quiet" ]; then
      want_hz="60"
    else
      want_hz="120"
    fi
  fi

  local cur_hz
  cur_hz=$(printf '%s' "$monitors_json" | jq -r '.[] | select(.description == "Samsung Display Corp. ATNA60HR07-0") | (.refreshRate + 0.5 | floor)' 2>/dev/null || true)
  [ "$cur_hz" = "$want_hz" ] && return 0

  local vrr=2
  [ "${HYPR_GPU_MODE:-}" = "nvidia" ] && vrr=0

  hyprctl eval \
    "hl.monitor({ output = 'desc:Samsung Display Corp. ATNA60HR07-0', mode = '2880x1800@${want_hz}', position = '5360x0', scale = ${scale}, bitdepth = 10, vrr = ${vrr}, cm = 'srgb' })" \
    >/dev/null 2>&1 || true
}

sleep 1
apply_refresh

while true; do
  stdbuf -oL dbus-monitor --system \
    "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/xyz/ljones'" \
    "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/org/freedesktop/UPower/devices/line_power_ACAD'" \
  | while IFS= read -r line; do
    case "$line" in
      *"member=PropertiesChanged"*)
        sleep 0.5
        while read -r -t 0.05 _; do :; done
        apply_refresh
        ;;
    esac
  done
  sleep 2
done

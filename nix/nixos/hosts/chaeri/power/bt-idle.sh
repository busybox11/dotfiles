set -u

readonly IDLE_TIMEOUT=300
idle_since=""

query_bt_state() {
  local json
  json=$(busctl call org.bluez / org.freedesktop.DBus.ObjectManager GetManagedObjects --json=short 2>/dev/null) || {
    printf 'false\t\n'
    return 0
  }
  printf '%s' "$json" | jq -r '
    (.data[0] // {}) as $objs |
    [
      $objs | to_entries[] | select(.value["org.bluez.Adapter1"]?.Powered?.data == true) | .key
    ] as $powered |
    (
      ([$objs | to_entries[] | select(.value["org.bluez.Adapter1"]?.Discovering?.data == true)] | length > 0) or
      ([$objs | to_entries[] | select(.value["org.bluez.Device1"]?.Connected?.data == true)] | length > 0)
    ) as $busy |
    "\($busy)\t\($powered | join(" "))"
  ' 2>/dev/null || printf 'false\t\n'
}

while true; do
  exec 3< <(
    exec stdbuf -oL dbus-monitor --system \
      "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',arg0='org.bluez.Adapter1'" \
      "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',arg0='org.bluez.Device1'" \
      "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/org/freedesktop/UPower/devices/line_power_ACAD'" \
      "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"
  )
  mon_pid=$!

  while true; do
    ac=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
    state=$(query_bt_state)
    IFS=$'\t' read -r busy powered_adapters <<< "$state"

    if [ "$ac" = "1" ] || [ -z "$powered_adapters" ] || [ "$busy" = "true" ]; then
      idle_since=""
      IFS= read -r -u 3 line || break
      while IFS= read -r -t 0.1 -u 3 _; do :; done
      continue
    fi

    if [ -z "$idle_since" ]; then
      idle_since=$SECONDS
    fi

    remaining=$((IDLE_TIMEOUT - (SECONDS - idle_since)))
    if [ "$remaining" -le 0 ]; then
      for adapter in $powered_adapters; do
        if busctl set-property org.bluez "$adapter" org.bluez.Adapter1 Powered b false 2>/dev/null; then
          echo "chaeri-bt-idle: powered off $adapter after ${IDLE_TIMEOUT}s idle on battery"
        fi
      done
      idle_since=""
      sleep 0.5
      while IFS= read -r -t 0.1 -u 3 _; do :; done
      continue
    fi

    rc=0
    IFS= read -r -t "$remaining" -u 3 line || rc=$?
    if [ "$rc" -eq 0 ]; then
      saw_sleep=0
      case "$line" in
        *"PrepareForSleep"*) saw_sleep=1 ;;
      esac
      while IFS= read -r -t 0.1 -u 3 extra; do
        case "$extra" in
          *"PrepareForSleep"*) saw_sleep=1 ;;
        esac
      done
      if [ "$saw_sleep" -eq 1 ]; then
        idle_since=""
      fi
    elif [ "$rc" -gt 128 ]; then
      :
    else
      break
    fi
  done

  exec 3<&-
  kill "$mon_pid" 2>/dev/null || true
  wait "$mon_pid" 2>/dev/null || true
  sleep 2
done

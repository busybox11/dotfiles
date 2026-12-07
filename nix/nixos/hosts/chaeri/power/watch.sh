set -u

sleep 1
chaeri-power-apply || true

while true; do
  stdbuf -oL dbus-monitor --system \
    "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/xyz/ljones'" \
    "type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/org/freedesktop/UPower/devices/line_power_ACAD'" \
  | while IFS= read -r line; do
    case "$line" in
      *"member=PropertiesChanged"*)
        sleep 0.5
        while read -r -t 0.05 _; do :; done
        chaeri-power-apply || true
        ;;
    esac
  done
  sleep 2
done

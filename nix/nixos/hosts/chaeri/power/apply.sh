set -u

exec 9>/run/chaeri-power.lock
flock -w 5 9 || exit 1

ac=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
profile=$(cat /sys/firmware/acpi/platform_profile 2>/dev/null || echo balanced)

boost=1
abm=0
wifi_ps=off

if [ "$ac" != "1" ]; then
  wifi_ps=on
  case "$profile" in
    quiet)
      boost=0
      abm=2
      ryzenadj --power-saving --stapm-limit=12000 --fast-limit=15000 --slow-limit=12000 >/dev/null 2>&1 || true
      ;;
    balanced)
      abm=2
      ryzenadj --stapm-limit=18000 --fast-limit=25000 --slow-limit=18000 >/dev/null 2>&1 || true
      ;;
    *)
      ryzenadj --stapm-limit=28000 --fast-limit=40000 --slow-limit=35000 >/dev/null 2>&1 || true
      ;;
  esac
fi

[ -w /sys/devices/system/cpu/cpufreq/boost ] &&
  echo "$boost" > /sys/devices/system/cpu/cpufreq/boost 2>/dev/null || true

if [ "$boost" = "1" ]; then
  for p in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -r "$p/cpuinfo_max_freq" ] && [ -w "$p/scaling_max_freq" ] || continue
    cat "$p/cpuinfo_max_freq" > "$p/scaling_max_freq" 2>/dev/null || true
  done
fi

for f in /sys/class/drm/card*-eDP-*/amdgpu/panel_power_savings; do
  [ -w "$f" ] && echo "$abm" > "$f" 2>/dev/null || true
done

for iface in $(iw dev 2>/dev/null | sed -n 's/^[[:space:]]*Interface //p'); do
  iw dev "$iface" set power_save "$wifi_ps" 2>/dev/null || true
done

echo "chaeri-power: ac=$ac profile=$profile boost=$boost abm=$abm wifi_ps=$wifi_ps"

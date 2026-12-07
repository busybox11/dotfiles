#!/usr/bin/env bash
# Lines:
# 1 amdgpu PPT path
# 2 nvidia runtime_status
# 3 nvidia /proc power
# 4 dual gpu (yes|no)
# 5 util backend: busy:<sysfs> | intel | nvidia
set -u

amd=""
for h in /sys/class/hwmon/hwmon*; do
  [ "$(cat "$h/name" 2>/dev/null)" = "amdgpu" ] || continue
  [ "$(cat "$h/power1_label" 2>/dev/null)" = "PPT" ] || continue
  for f in "$h/power1_input" "$h/power1_average"; do
    if [ -r "$f" ]; then
      amd=$f
      break
    fi
  done
  [ -n "$amd" ] && break
done
printf '%s\n' "$amd"

sys=""
nvidia=0
amd_pci=0
for d in /sys/bus/pci/devices/*; do
  vendor=$(cat "$d/vendor" 2>/dev/null) || continue
  case "$vendor" in
    0x10de)
      nvidia=1
      if [ -z "$sys" ] && [ -r "$d/power/runtime_status" ]; then
        sys="$d/power/runtime_status"
      fi
      ;;
    0x1002) amd_pci=1 ;;
  esac
done
printf '%s\n' "$sys"

proc=""
for p in /proc/driver/nvidia/gpus/*/power; do
  if [ -r "$p" ]; then
    proc=$p
    break
  fi
done
printf '%s\n' "$proc"

if [ "$nvidia" = 1 ] && [ "$amd_pci" = 1 ]; then
  printf 'yes\n'
else
  printf 'no\n'
fi

for p in /sys/class/drm/card[0-9]/device/gpu_busy_percent; do
  if [ -r "$p" ]; then
    printf 'busy:%s\n' "$p"
    exit 0
  fi
done
for p in /sys/class/drm/card[0-9]/device/vendor; do
  [ -r "$p" ] || continue
  if [ "$(cat "$p")" = "0x8086" ]; then
    printf 'intel\n'
    exit 0
  fi
done
printf 'nvidia\n'

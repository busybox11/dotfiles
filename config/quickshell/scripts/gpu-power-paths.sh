#!/usr/bin/env bash
# Lines: amdgpu PPT, nvidia runtime_status, nvidia /proc power (empty if missing).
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
for d in /sys/bus/pci/devices/*; do
  [ "$(cat "$d/vendor" 2>/dev/null)" = "0x10de" ] || continue
  if [ -r "$d/power/runtime_status" ]; then
    sys="$d/power/runtime_status"
    break
  fi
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

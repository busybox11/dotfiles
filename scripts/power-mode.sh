#!/usr/bin/env bash
set -euo pipefail

mode="${1:-}"
case "$mode" in
  quiet)
    asusctl profile set Quiet
    ;;
  balanced)
    asusctl profile set Balanced
    ;;
  performance)
    asusctl profile set Performance
    ;;
  *)
    echo "usage: power-mode {quiet|balanced|performance}" >&2
    exit 1
    ;;
esac

echo "power mode: $mode"

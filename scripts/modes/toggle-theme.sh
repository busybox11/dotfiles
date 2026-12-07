#!/usr/bin/env bash
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}"
state_file="$state_dir/appearance-mode"
mkdir -p "$state_dir"

current="dark"
if [ -f "$state_file" ]; then
  current=$(cat "$state_file")
fi

if [ "$current" = "dark" ]; then
  next="light"
else
  next="dark"
fi

wallpaper="${HOME}/.local/share/appearance/wallpaper"
config="${HOME}/.config/matugen/config.toml"

if [ ! -f "$wallpaper" ]; then
  echo "wallpaper not found: $wallpaper" >&2
  exit 1
fi
if [ ! -f "$config" ]; then
  echo "matugen config not found: $config" >&2
  exit 1
fi

echo "Switching to $next mode"

if ! timeout 60 matugen image "$wallpaper" -c "$config" -m "$next" -q --source-color-index 0; then
  echo "matugen failed" >&2
  exit 1
fi

if command -v gsettings >/dev/null 2>&1; then
  if [ "$next" = "dark" ]; then
    gtk_theme="adw-gtk3-dark"
    icon_theme="Papirus-Dark"
  else
    gtk_theme="adw-gtk3"
    icon_theme="Papirus-Light"
  fi
  gsettings set org.gnome.desktop.interface color-scheme "prefer-$next" || true
  gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme" || true
  gsettings set org.gnome.desktop.interface icon-theme "$icon_theme" || true
fi

if command -v kwriteconfig6 >/dev/null 2>&1; then
  if [ "$next" = "dark" ]; then
    icon_theme="Papirus-Dark"
  else
    icon_theme="Papirus-Light"
  fi
  kwriteconfig6 --file kdeglobals --group Icons --key Theme "$icon_theme" || true
fi

echo "$next" > "$state_file"
echo "Done: $next"

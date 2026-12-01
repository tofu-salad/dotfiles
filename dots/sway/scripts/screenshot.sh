#!/usr/bin/env bash
set -euo pipefail

mode="${1:-full}"
dir="${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}"

notify() {
	notify-send -i "$1" "Screenshot saved" "$(basename "$1")"
}

case "$mode" in
	full)
		mkdir -p "$dir"
		file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
		grim "$file"
		wl-copy < "$file"
		notify "$file"
		;;
	region)
		mkdir -p "$dir"
		file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
		grim -g "$(slurp)" "$file"
		wl-copy < "$file"
		notify "$file"
		;;
	color)
		hyprpicker -a -n
		;;
	*)
		echo "usage: $0 [full|region|color]" >&2
		exit 2
		;;
esac

#!/usr/bin/env bash

dir="$HOME/.config/waybar/icons"

choice=$(
        {
                printf 'Logout\0icon\x1f%s\n' "$dir/log-out.png"
                printf 'Shutdown\0icon\x1f%s\n' "$dir/power.png"
        } | fuzzel --dmenu --hide-prompt --lines 2 --width 20 --minimal-lines \
                --anchor top-right
)

case "$choice" in
        Logout)
                if [ -n "${SWAYSOCK:-}" ]; then
                        swaymsg exit
                elif [ -n "${NIRI_SOCKET:-}" ]; then
                        niri msg action quit
                elif [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
                        hyprctl dispatch exit
                else
                        loginctl terminate-user "$USER"
                fi
                ;;
        Shutdown) systemctl poweroff ;;
esac

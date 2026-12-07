#!/usr/bin/env bash

dir="$HOME/.config/waybar/icons"

choice=$(
        {
                printf 'Lock\n'
                printf 'Logout\0icon\x1f%s\n' "$dir/log-out.png"
                printf 'Suspend\n'
                printf 'Reboot\0icon\x1f%s\n' "$dir/restart.png"
                printf 'Shutdown\0icon\x1f%s\n' "$dir/power.png"
        } | fuzzel --dmenu --hide-prompt --lines 5 --width 20 --minimal-lines \
                --anchor top-right
)

case "$choice" in
        Lock) swaylock -f ;;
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
        Suspend) systemctl suspend ;;
        Reboot) systemctl reboot ;;
        Shutdown) systemctl poweroff ;;
esac

#!/usr/bin/env bash

choice=$(
        {
                printf '󰌾 Lock\n'
                printf '󰍃 Logout\n'
                printf '󰒲 Suspend\n'
                printf '󰜉 Reboot\n'
                printf '󰐥 Shutdown\n'
        } | fuzzel --dmenu --hide-prompt --lines 5 --width 20 --minimal-lines \
                --anchor top-right
)

case "$choice" in
        *Lock) swaylock -f ;;
        *Logout)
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
        *Suspend) systemctl suspend ;;
        *Reboot) systemctl reboot ;;
        *Shutdown) systemctl poweroff ;;
esac

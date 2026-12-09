#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_ram — open Activity Monitor, or close it if it is in front.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if pgrep -xq "Activity Monitor"; then
    FRONTMOST="$(osascript -e 'tell application "System Events" to get name of first process whose frontmost is true')"
    if [ "$FRONTMOST" = "Activity Monitor" ]; then
        pkill -x "Activity Monitor"
        # AM was frontmost → now closed: revert to pressure-based color
        PRESSURE="$(sysctl -n kern.memorystatus_vm_pressure_level)"
        case "$PRESSURE" in
            2) ICON_COLOR="icon.color=$COLOR_WARN" ;;
            4) ICON_COLOR="icon.color=$COLOR_ALERT" ;;
            *) ICON_COLOR="icon.color=$COLOR_TEXT" ;;
        esac
        sketchybar --set ram "$ICON_COLOR"
    else
        open -a "Activity Monitor"
        # AM was open but not frontmost → focus it; color stays dimmed
    fi
else
    open -a "Activity Monitor"
    # AM was closed → now open: immediately show dimmed color
    sketchybar --set ram icon.color="$COLOR_DIM"
fi

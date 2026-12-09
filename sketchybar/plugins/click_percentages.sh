#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_percentages — open Disk Utility, or close it if it is in front.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if pgrep -xq "Disk Utility"; then
    FRONTMOST="$(osascript -e 'tell application "System Events" to get name of first process whose frontmost is true')"
    if [ "$FRONTMOST" = "Disk Utility" ]; then
        pkill -x "Disk Utility"
        # DU was frontmost → now closed: revert to default color
        sketchybar --set percentages icon.color="$COLOR_TEXT"
    else
        open -a "Disk Utility"
        # DU was open but not frontmost → focus it; color stays dimmed
    fi
else
    open -a "Disk Utility"
    # DU was closed → now open: immediately show dimmed color
    sketchybar --set percentages icon.color="$COLOR_DIM"
fi

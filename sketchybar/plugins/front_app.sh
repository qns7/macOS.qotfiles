#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# front_app — name of the app in front; orange for iTerm2, "..." for TRex.
#
# Runs on: front_app_switched
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if [ "$SENDER" = "front_app_switched" ]; then
    if [ "$INFO" = "TRex" ]; then
        sketchybar --set front_app icon.color="$COLOR_TEXT"
        TEXT="..."
    elif [ "$INFO" = "iTerm2" ]; then
        sketchybar --set front_app icon.color="$COLOR_ACTIVE"
        TEXT="$INFO"
    else
        sketchybar --set front_app icon.color="$COLOR_TEXT"
        TEXT="$INFO"
    fi
    sketchybar --set front_app icon="$TEXT"
fi

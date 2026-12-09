#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# kb — the "KC" item is orange while KeyboardCleanTool is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3

STATUS=$(pgrep -x KeyboardCleanTool)

if [ "$STATUS" = "" ]; then
    sketchybar --set kb icon.color="$COLOR_DIM"
else
    sketchybar --set kb icon.color="$COLOR_ACTIVE"
fi

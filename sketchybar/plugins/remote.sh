#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# remote — the "REM" item is orange while "Remote for Mac" is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3

STATUS=$(pgrep -x "Remote for Mac")

if [ "$STATUS" = "" ]; then
    sketchybar --set remote icon.color="$COLOR_DIM"
else
    sketchybar --set remote icon.color="$COLOR_ACTIVE"
fi

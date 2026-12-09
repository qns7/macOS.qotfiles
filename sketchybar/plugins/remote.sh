#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# remote — the "REM" item is orange while "Remote for Mac" is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x "Remote for Mac")

if [ "$STATUS" = "" ]; then
    sketchybar --set remote icon.color="$COLOR_DIM"
else
    sketchybar --set remote icon.color="$COLOR_ACTIVE"
fi

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# kb — the "KC" item is orange while KeyboardCleanTool is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x KeyboardCleanTool)

if [ "$STATUS" = "" ]; then
    sketchybar --set kb icon.color="$COLOR_DIM"
else
    sketchybar --set kb icon.color="$COLOR_ACTIVE"
fi

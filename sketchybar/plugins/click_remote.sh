#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_remote — start or force-quit "Remote for Mac".
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

STATUS=$(pgrep -x "Remote for Mac")

if [ "$STATUS" = "" ]; then
    sketchybar --set remote icon.color="$COLOR_ACTIVE"
    sleep 1
    open -a "Remote for Mac"
else
    sketchybar --set remote icon.color="$COLOR_DIM"
    sleep 1
    pkill -9 -f "Remote for Mac"
    sleep 1
    "$HOME/.config/sketchybar/plugins/remote.sh"
fi

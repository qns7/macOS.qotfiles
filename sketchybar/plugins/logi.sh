#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# logi — the "CAM" item is orange while Logi Tune is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x "LogiTune")

if [ "$STATUS" = "" ]; then
    sketchybar --set logi icon.color="$COLOR_DIM"
else
    sketchybar --set logi icon.color="$COLOR_ACTIVE"
fi

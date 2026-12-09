#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# elgato — the "ELG" item is orange while Elgato Control Center is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x "Elgato Control Center")

if [ "$STATUS" = "" ]; then
    sketchybar --set elgato icon.color="$COLOR_DIM"
else
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
fi

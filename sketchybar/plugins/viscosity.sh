#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# viscosity — the "VPN" item is orange while Viscosity is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x Viscosity)

if [ "$STATUS" = "" ]; then
    sketchybar --set viscosity icon.color="$COLOR_DIM"
else
    sketchybar --set viscosity icon.color="$COLOR_ACTIVE"
fi

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# radio — the radio item is orange while the radio script is playing.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give the radio a click just started or stopped time to settle

PID_FILE="/tmp/mpv_radio.pid"
if [[ -f "$PID_FILE" ]]; then
    sketchybar --set radio icon.color="$COLOR_ACTIVE"
else
    sketchybar --set radio icon.color="$COLOR_DIM"
fi

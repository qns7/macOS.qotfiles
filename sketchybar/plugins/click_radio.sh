#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_radio — radio on/off (the radio item is currently disabled in
#              sketchybarrc). Note: sends fn - r, which skhd maps to hyper - r.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

PID_FILE="/tmp/mpv_radio.pid"
skhd -k "fn - r"
sleep 0.1
if [[ -f "$PID_FILE" ]]; then
    sketchybar --set radio icon.color="$COLOR_ACTIVE"
else
    sketchybar --set radio icon.color="$COLOR_DIM"
fi

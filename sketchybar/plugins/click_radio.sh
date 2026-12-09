#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_radio — radio on/off, then colour the item by the radio's state.
#              (The radio item is switched off in sketchybarrc.)
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

PID_FILE="/tmp/mpv_radio.pid"
radio
sleep 0.1
if [[ -f "$PID_FILE" ]]; then
    sketchybar --set radio icon.color="$COLOR_ACTIVE"
else
    sketchybar --set radio icon.color="$COLOR_DIM"
fi

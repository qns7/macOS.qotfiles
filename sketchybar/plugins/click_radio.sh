#!/bin/bash
source "$HOME/.config/lib/common.sh"

PID_FILE="/tmp/mpv_radio.pid"
skhd -k "fn - r"
sleep 0.1
if [[ -f "$PID_FILE" ]]; then
    sketchybar --set radio icon.color=$COLOR_ACTIVE
else
    sketchybar --set radio icon.color=$COLOR_DIM
fi

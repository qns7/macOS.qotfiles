#!/bin/bash
source "$HOME/.config/lib/common.sh"

sleep 3

PID_FILE="/tmp/mpv_radio.pid"
if [[ -f "$PID_FILE" ]]; then
    sketchybar --set radio icon.color=$COLOR_ACTIVE
else
    sketchybar --set radio icon.color=$COLOR_DIM
fi

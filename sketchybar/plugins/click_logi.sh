#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_logi — start Logi Tune (and centre its window) or bring it back to the
#              front if it is already running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sketchybar --set logi icon.color="$COLOR_ACTIVE"
if pgrep -xq "LogiTune"; then
    open -a "Logi Tune"
    osascript -e 'tell application "Logi Tune" to activate' >/dev/null 2>&1
else
    sleep 0.1
    open -a "Logi Tune"
    sleep 3.7
    skhd -k "ctrl + fn - c"
    sleep 1
fi
"$HOME/.config/sketchybar/plugins/logi.sh"

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_logi — start Logi Tune (if not running) and centre its window.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sketchybar --set logi icon.color="$COLOR_ACTIVE"
sleep 0.1
! pgrep -x "LogiTune" > /dev/null && open -a "Logi Tune" && sleep 3.7 && skhd -k "ctrl + fn - c"
sleep 1
"$HOME/.config/sketchybar/plugins/logi.sh"

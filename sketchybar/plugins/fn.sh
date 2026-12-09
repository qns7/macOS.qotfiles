#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# fn — "FN" (dim) when F1–F12 are function keys, "SF" when they are media keys.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give the setting a click just changed time to apply

if [ "$(defaults read -g com.apple.keyboard.fnState)" = 1 ]; then
    sketchybar --set fn icon="FN"
    sketchybar --set fn icon.color="$COLOR_DIM"
else
    sketchybar --set fn icon="SF"
    sketchybar --set fn icon.color="$COLOR_TEXT"
fi

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# week — calendar week number; orange while the macOS menu bar is shown.
#        Runs every 120 s.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sketchybar --set week label="$(date +'%V')"
if [ "$(yabai -m config menubar_opacity)" = 0.0000 ]; then
    sketchybar --set week label.color="$COLOR_TEXT"
else
    sketchybar --set week label.color="$COLOR_ACTIVE"
fi

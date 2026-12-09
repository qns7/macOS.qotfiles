#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_week — show / hide the macOS menu bar (yabai menubar_opacity);
#              the week number turns orange while the menu bar is shown.
#
# Also used by the sec_dot item and ctrl + shift - return (skhd/ctrl_hotkeys).
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

CURRENT_COLOR=$(sketchybar --query week | jq -r '.label.color')
if [ "$CURRENT_COLOR" = "$COLOR_TEXT" ]; then
    sketchybar --set week label.color="$COLOR_ACTIVE"
else
    sketchybar --set week label.color="$COLOR_TEXT"
fi
yabaitoggle "yabai -m config menubar_opacity"
"$HOME/.config/sketchybar/plugins/week.sh"

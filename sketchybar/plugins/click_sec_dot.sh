#!/bin/bash
source "$HOME/.config/lib/common.sh"

CURRENT_COLOR=$(/opt/homebrew/bin/sketchybar --query week | jq -r '.label.color')
if [ "$CURRENT_COLOR" = "$COLOR_TEXT" ]; then
    /opt/homebrew/bin/sketchybar --set week label.color=$COLOR_ACTIVE
else
    /opt/homebrew/bin/sketchybar --set week label.color=$COLOR_TEXT
fi
/Users/q/bin/yabaitoggle "/opt/homebrew/bin/yabai -m config menubar_opacity"
/Users/q/.config/sketchybar/plugins/week.sh

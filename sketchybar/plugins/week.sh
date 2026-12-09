#!/bin/bash
source "$HOME/.config/lib/common.sh"

sketchybar --set week label="$(date +'%V')"
if [ "$(/opt/homebrew/bin/yabai -m config menubar_opacity)" = 0.0000 ]; then
    /opt/homebrew/bin/sketchybar --set week label.color=$COLOR_TEXT    
else
    /opt/homebrew/bin/sketchybar --set week label.color=$COLOR_ACTIVE
fi

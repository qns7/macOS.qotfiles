#!/bin/bash
source "$HOME/.config/lib/common.sh"

STATUS=$(pgrep -x Viscosity)

if [ "$STATUS" = "" ]; then
    sketchybar --set viscosity icon.color=$COLOR_ACTIVE
    sleep 0.37
    open -a "Viscosity"; osascript -e 'tell application "Viscosity" to connect "KIT IPv4"'
else
    sketchybar --set viscosity icon.color=$COLOR_DIM
    sleep 0.37
    osascript -e 'tell application "Viscosity" to quit'
fi

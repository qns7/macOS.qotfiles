#!/bin/bash
source "$HOME/.config/lib/common.sh"

sleep 3

STATUS=$(pgrep -x "Elgato Control Center")

if [ "$STATUS" = "" ]; then
    sketchybar --set elgato icon.color=$COLOR_DIM
else
    sketchybar --set elgato icon.color=$COLOR_ACTIVE
fi

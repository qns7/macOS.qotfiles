#!/bin/bash
source "$HOME/.config/lib/common.sh"

sleep 3

STATUS=$(pgrep -x "Remote for Mac")

if [ "$STATUS" = "" ]; then
    sketchybar --set remote icon.color=$COLOR_DIM
else
    sketchybar --set remote icon.color=$COLOR_ACTIVE
fi

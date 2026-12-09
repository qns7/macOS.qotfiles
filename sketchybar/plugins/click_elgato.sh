#!/bin/bash
source "$HOME/.config/lib/common.sh"

STATUS=$(pgrep -x "Elgato Control Center")

if [ "$STATUS" = "" ]; then
    sketchybar --set elgato icon.color=$COLOR_ACTIVE
    # sleep 0.37
    open -a "Elgato Control Center"
    sleep 0.1
    open -a "Elgato Control Center"
    sleep 0.1
    skhd -k "ctrl - down"
else
    sketchybar --set elgato icon.color=$COLOR_DIM
    killall "Elgato Control Center" &> /dev/null
    # sleep 0.37
    # osascript -e 'tell application "Elgato Control Center" to quit'
fi
/Users/q/.config/sketchybar/plugins/elgato.sh

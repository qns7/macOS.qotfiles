#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_elgato — start Elgato Control Center (and centre its window) or quit it.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

STATUS=$(pgrep -x "Elgato Control Center")

if [ "$STATUS" = "" ]; then
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
    open -a "Elgato Control Center"
    sleep 0.1
    open -a "Elgato Control Center"
    sleep 0.1
    skhd -k "ctrl - down"
else
    sketchybar --set elgato icon.color="$COLOR_DIM"
    killall "Elgato Control Center" &> /dev/null
fi
"$HOME/.config/sketchybar/plugins/elgato.sh"

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_elgato — start or quit Elgato Control Center.
#                (Since a recent update it lives only in the menu bar — toggle the menu bar
#                with the week item or ctrl + shift + return to reach its icon.)
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

STATUS=$(pgrep -f "$ELGATO_APP_EXE")

if [ "$STATUS" = "" ]; then
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
    open -b "$ELGATO_APP_ID"
else
    sketchybar --set elgato icon.color="$COLOR_DIM"
    pkill -f "$ELGATO_APP_EXE"     # by path: never touches macOS's own Control Center
fi
"$HOME/.config/sketchybar/plugins/elgato.sh"

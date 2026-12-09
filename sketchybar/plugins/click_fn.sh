#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_fn — switch the F1–F12 row between function keys and media keys
#            (macOS "Use F1, F2, etc. keys as standard function keys").
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if [ "$(sketchybar --query fn | jq -r '.icon.color')" = "$COLOR_TEXT" ]; then
    sketchybar --set fn icon="FN"
    sketchybar --set fn icon.color="$COLOR_DIM"
else
    sketchybar --set fn icon="SF"
    sketchybar --set fn icon.color="$COLOR_TEXT"
fi
CURRENT=$(defaults read -g com.apple.keyboard.fnState)
((CURRENT == 1)) && NEW=false || NEW=true
defaults write -g com.apple.keyboard.fnState -bool "$NEW"
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
sleep 0.37
"$HOME/.config/sketchybar/plugins/fn.sh"   # re-read the setting

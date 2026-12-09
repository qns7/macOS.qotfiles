#!/bin/bash
source "$HOME/.config/lib/common.sh"

if [ "$(sketchybar --query fn | jq -r '.icon.color')" = "$COLOR_TEXT" ]; then
    sketchybar --set fn icon="FN"
    sketchybar --set fn icon.color=$COLOR_DIM
else
    sketchybar --set fn icon="SF"
    sketchybar --set fn icon.color=$COLOR_TEXT
fi
CURRENT=$(defaults read -g com.apple.keyboard.fnState)
((CURRENT == 1)) && NEW=false || NEW=true
defaults write -g com.apple.keyboard.fnState -bool $NEW
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
sleep 0.37
sketchybar --update

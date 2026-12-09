#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_audio — open SoundID Reference, or close its window if it is in front.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"   # the bar's PATH has no ~/bin (close_soundid)

if [[ $(yabai -m query --windows --window | jq -r '.app') != "SoundID Reference" ]]; then
    open -a "SoundID Reference"
else
    close_soundid
fi

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_audio — open SoundID Reference, or close its window if it is in front.
# ─────────────────────────────────────────────────────────────────────────────
if [[ $(yabai -m query --windows --window | jq -r '.app') != "SoundID Reference" ]]; then
    open -a "SoundID Reference"
else
    close_soundid
fi

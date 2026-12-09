#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# audio — volume and output device: "<volume>:<device>"
#
#   XX: muted            (dim)
#   AI: SoundID or the Babyface — volume is controlled there, not by macOS
#   FF: 100 %            (red)
#   00–99: volume in percent
#
# Runs on: volume_change (the device name is refreshed on every run).
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

OUTPUT="$(SwitchAudioSource -c | tr -cd '[:alpha:]')"   # device name, letters only

if [ "$SENDER" = "volume_change" ]; then
    if [ "$INFO" = 0 ]; then
        ICON="XX:"; COLOR=$COLOR_DIM
    elif [[ $OUTPUT =~ ^(SoundIDReference|BabyfacePro)$ ]]; then
        ICON="AI:"; COLOR=$COLOR_TEXT
    elif [ "$INFO" -eq 100 ]; then
        ICON="FF:"; COLOR=$COLOR_ALERT
    else
        ICON="$(printf "%02d:" "$INFO")"; COLOR=$COLOR_TEXT
    fi
    sketchybar --set audio icon="$ICON"
    sketchybar --set audio icon.color="$COLOR"
    sketchybar --set audio label.color="$COLOR"
fi

sketchybar --set audio label="$OUTPUT"

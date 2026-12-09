#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# audio — volume and output device: "<volume>:<device>"
#
#   XX: muted            (dim)
#   AI: SoundID or the Babyface — volume is controlled there, not by macOS
#   FF: 100 %            (red)
#   00–99: volume in percent
#
# Runs on: volume_change, space_refresh. On space_refresh (e.g. after the
# output device was switched, or a bar reload) the volume isn't passed in, so
# it is read here — otherwise the icon kept the previous device's value.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

OUTPUT="$(SwitchAudioSource -c | tr -cd '[:alpha:]')"   # device name, letters only

if [ "$SENDER" != "volume_change" ]; then
    INFO=$(osascript -e 'set s to get volume settings' \
                     -e 'if output muted of s then return 0' \
                     -e 'return output volume of s' 2>/dev/null)
fi

if [[ "$INFO" =~ ^[0-9]+$ || $OUTPUT =~ ^(SoundIDReference|BabyfacePro)$ ]]; then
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

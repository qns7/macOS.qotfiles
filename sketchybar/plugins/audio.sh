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

# 2 s timeout: if coreaudiod is restarting or wedged, exit cleanly instead of
# piling up hung SwitchAudioSource processes on every space_refresh
RAW_OUTPUT="$(t 2 SwitchAudioSource -c 2>/dev/null)" || exit 0
OUTPUT="$(tr -cd '[:alpha:]' <<< "$RAW_OUTPUT")"   # device name, letters only
[[ -n "$OUTPUT" ]] || exit 0

# space_refresh comes with every window / space change: only act when the
# output device changed since the last run (osascript costs ~0.1 s)
LAST_OUTPUT=/tmp/sketchybar_audio_output
[[ "$SENDER" == space_refresh && "$OUTPUT" == "$(cat "$LAST_OUTPUT" 2>/dev/null)" ]] && exit 0
echo "$OUTPUT" > "$LAST_OUTPUT"

if [ "$SENDER" != "volume_change" ]; then
    # "is true": devices without a mute switch report missing value
    INFO=$(osascript -e 'set s to get volume settings' \
                     -e 'if output muted of s is true then return 0' \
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
    sketchybar --set audio icon="$ICON" icon.color="$COLOR" label.color="$COLOR" label="$OUTPUT"
else
    sketchybar --set audio label="$OUTPUT"
fi

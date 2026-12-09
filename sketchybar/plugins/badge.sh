#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# badge — Thunderbird: white envelope = unread mail, dim envelope = no
#         unread mail, dim XX = Thunderbird not running.
#
# Runs every 30 s and on front_app_switched; quit_script / thunderbird_start
# call it directly.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

BADGE=$(lsappinfo -all info -app Thunderbird -only StatusLabel | sed -nr 's/\"StatusLabel\"=\{ \"label\"=\"(.+)\" \}$/\1/p')

if [ -n "$BADGE" ] && [ "$BADGE" -ge 1 ]; then
    sketchybar --set badge updates=on \
                           icon="􀍖" \
                           icon.font.size=17 \
                           icon.color="$COLOR_WHITE" \
                           icon.y_offset=1
elif [ "$(pgrep -x thunderbird)" = "" ]; then
    sketchybar --set badge updates=off \
                           icon="XX" \
                           icon.font.size=19 \
                           icon.color="$COLOR_DIM" \
                           icon.y_offset=0
else
    sketchybar --set badge updates=on \
                           icon="􀍖" \
                           icon.font.size=17 \
                           icon.color="$COLOR_DIM" \
                           icon.y_offset=1
fi

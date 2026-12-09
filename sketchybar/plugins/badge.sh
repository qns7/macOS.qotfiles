#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# badge — Thunderbird: white envelope = unread mail, dim envelope = no
#         unread mail, dim XX = Thunderbird not running.
#
# Runs every 30 s and on front_app_switched / apps_changed; quit_script /
# thunderbird_start call it directly. While Thunderbird isn't running only the
# 30 s timer stops (update_freq=0) — updates=off would also block the events,
# and the item would stay on XX after Thunderbird is started another way.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

BADGE=$(lsappinfo -all info -app Thunderbird -only StatusLabel | sed -nr 's/\"StatusLabel\"=\{ \"label\"=\"(.+)\" \}$/\1/p')

if [[ "$BADGE" =~ ^[0-9]+$ ]] && (( BADGE >= 1 )); then
    sketchybar --set badge updates=on update_freq=30 \
                           icon="􀍖" \
                           icon.font.size=17 \
                           icon.color="$COLOR_WHITE" \
                           icon.y_offset=1
elif [ "$(pgrep -x thunderbird)" = "" ]; then
    sketchybar --set badge updates=on update_freq=0 \
                           icon="XX" \
                           icon.font.size=19 \
                           icon.color="$COLOR_DIM" \
                           icon.y_offset=0
else
    sketchybar --set badge updates=on update_freq=30 \
                           icon="􀍖" \
                           icon.font.size=17 \
                           icon.color="$COLOR_DIM" \
                           icon.y_offset=1
fi

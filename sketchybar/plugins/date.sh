#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# date — "DD.MM" plus ":<weekday 1–7>"; "HH:MM" in white while
#        /tmp/show.clock exists (click_date.sh). Runs every 120 s.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if [ -f /tmp/show.clock ]; then
    sketchybar --set date icon="$(date +'%H:%M')" \
                          icon.font.style="Medium" \
                          icon.color="$COLOR_WHITE"
else
    sketchybar --set date icon="$(date +'%d.%m')" \
                          icon.font.style="Regular" \
                          icon.color="$COLOR_TEXT"
fi
sketchybar --set date label="$(date +':%u')"

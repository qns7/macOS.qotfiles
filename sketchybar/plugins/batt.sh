#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# batt — battery: "<percent>C" while on power, "<percent>B" on battery;
#        FF = 100 %. Shows nothing on a Mac without a battery.
#
# Runs every 30 s and on system_woke / power_source_change.
# ─────────────────────────────────────────────────────────────────────────────
BATTERY="$(pmset -g batt | grep -Eo "\d+%" | cut -d% -f1)"
[ -z "$BATTERY" ] && exit 0
[ "$BATTERY" -eq 100 ] && BATTERY="FF"

if pmset -g batt | grep -q 'AC Power'; then
    sketchybar --set batt icon="${BATTERY}C"
else
    sketchybar --set batt icon="${BATTERY}B"
fi

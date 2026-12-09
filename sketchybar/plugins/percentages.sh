#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# percentages — disk usage: "$:<internal>I.<macData>E.<Screenshots>S:"
#
# Percent used of the internal disk, the external "macData" disk and the
# "Screenshots" volume; XX when a volume isn't mounted. Dim while Disk
# Utility is open (click_percentages.sh toggles it).
#
# Runs every 30 s and on system_woke / power_source_change.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

DISK1="$(df -H | grep -E '^/dev/.* /System/Volumes/Data$' | awk '{ printf("%02.0f\n", $5) }' | tr -d '%')"
DISK2="$(df -H | grep -E 'macData' | awk '{ printf("%02.0f\n", $5) }' | tr -d '%' )"
DISK2="${DISK2:-XX}"
DISK3="$(df -H | grep -E '/Volumes/Screenshots$' | awk '{ printf("%02.0f\n", $5) }' | tr -d '%')"
DISK3="${DISK3:-XX}"

if pgrep -xq "Disk Utility"; then
    ICON_COLOR="icon.color=$COLOR_DIM"
else
    ICON_COLOR="icon.color=$COLOR_TEXT"
fi

sketchybar --set percentages "$ICON_COLOR" icon="$:${DISK1}I.${DISK2}E.${DISK3}S:"

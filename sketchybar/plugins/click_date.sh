#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_date — show the time instead of the date for 3.7 s.
#
# date.sh shows HH:MM while /tmp/show.clock exists. A new click restarts
# the 3.7 s (the previous run is stopped first).
#
# Also: ctrl + cmd - c  (skhd/ctrl_hotkeys)
# ─────────────────────────────────────────────────────────────────────────────
PID_FILE="/tmp/show_clock.pid"
DATE_PLUGIN="$HOME/.config/sketchybar/plugins/date.sh"

if [ -f "$PID_FILE" ]; then
    OLD_PID=$(cat "$PID_FILE")
    if ps -p "$OLD_PID" > /dev/null 2>&1; then
        kill "$OLD_PID" 2>/dev/null
    fi
    rm -f "$PID_FILE"
fi
echo $$ > "$PID_FILE"

touch /tmp/show.clock
"$DATE_PLUGIN"
sleep 3.7
rm -f /tmp/show.clock
"$DATE_PLUGIN"

rm -f "$PID_FILE"

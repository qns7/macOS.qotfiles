#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# elgato — the "ELG" item is orange while keylight_ui (or Elgato Control Center)
#          is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

if pgrep -xq keylight_ui || pgrep -f "$ELGATO_APP_EXE" >/dev/null; then
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
else
    sketchybar --set elgato icon.color="$COLOR_DIM"
fi

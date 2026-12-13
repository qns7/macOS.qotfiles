#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_elgato — toggle DeskLight.app (tools/DeskLight) centred on the built-in
#                display.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if pgrep -xq DeskLight; then
    sketchybar --set elgato icon.color="$COLOR_DIM"
    pkill -x DeskLight
else
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
    BUILTIN=$(builtin_display_index)
    center_cursor_on_display "${BUILTIN:-}"
    open -b "$DESKLIGHT_APP_ID" --args --url "$KEYLIGHT_URL" --y-offset "$BUILTIN_DISPLAY_Y_OFFSET" --sketchybar-item elgato
fi

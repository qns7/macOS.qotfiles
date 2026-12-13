#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_elgato — toggle the lightweight DeskLight control panel
#                (tools/DeskLight) centred on the built-in display.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

if pgrep -xq DeskLight; then
    sketchybar --set elgato icon.color="$COLOR_DIM"
    pkill -x DeskLight
else
    sketchybar --set elgato icon.color="$COLOR_ACTIVE"
    BUILTIN=$(builtin_display_index)
    center_cursor_on_display "${BUILTIN:-}"
    DeskLight --url "$KEYLIGHT_URL" --y-offset "$BUILTIN_DISPLAY_Y_OFFSET" --sketchybar-item elgato </dev/null >/dev/null 2>&1 &
fi

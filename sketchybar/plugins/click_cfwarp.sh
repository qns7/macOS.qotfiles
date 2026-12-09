#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_cfwarp — connect / disconnect Cloudflare WARP (the "CFW" item).
#
# Connected or connecting → disconnect and quit the app (dim).
# Disconnected            → open the app and connect (orange).
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

STATUS=$(warp-cli status) || exit 1

case "$STATUS" in
    *"Status update: Connected"*|*"Status update: Connecting"*)
        warp-cli disconnect || exit 1
        sketchybar --set cfwarp icon.color="$COLOR_DIM"
        sleep 0.37
        osascript -e 'if application "Cloudflare WARP" is running then tell application "Cloudflare WARP" to quit'
        ;;
    *"Status update: Disconnected"*)
        open -a "Cloudflare WARP"
        warp-cli connect || exit 1
        sketchybar --set cfwarp icon.color="$COLOR_ACTIVE"
        ;;
    *)
        echo "Unexpected WARP status: $STATUS" >&2
        exit 1
        ;;
esac

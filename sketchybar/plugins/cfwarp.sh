#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# cfwarp — the "CFW" item is orange while Cloudflare WARP is running.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

sleep 3   # give an app a click just started or quit time to show up in (or vanish from) pgrep

STATUS=$(pgrep -x "Cloudflare WARP")   # the app (its daemon, CloudflareWARP, doesn't decide)

if [ "$STATUS" = "" ]; then
    sketchybar --set cfwarp icon.color="$COLOR_DIM"
else
    sketchybar --set cfwarp icon.color="$COLOR_ACTIVE"
fi

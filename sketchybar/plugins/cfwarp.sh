#!/bin/bash
source "$HOME/.config/lib/common.sh"

sleep 3

STATUS=$(pgrep -x "Cloudflare WARP" && pgrep -x "CloudflareWARP")

if [ "$STATUS" = "" ]; then
    sketchybar --set cfwarp icon.color=$COLOR_DIM
else
    sketchybar --set cfwarp icon.color=$COLOR_ACTIVE
fi

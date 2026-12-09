#!/bin/bash
source "$HOME/.config/lib/common.sh"

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

STATUS=$(warp-cli status) || exit 1

case "$STATUS" in
    *"Status update: Connected"*|*"Status update: Connecting"*)
        warp-cli disconnect || exit 1

        sketchybar --set cfwarp icon.color=$COLOR_DIM
        sleep 0.37

        osascript -e 'if application "Cloudflare WARP" is running then tell application "Cloudflare WARP" to quit'
        ;;

    *"Status update: Disconnected"*)
        open -a "Cloudflare WARP"
        warp-cli connect || exit 1

        sketchybar --set cfwarp icon.color=$COLOR_ACTIVE
        ;;

    *)
        echo "Unexpected WARP status: $STATUS" >&2
        exit 1
        ;;
esac

# #!/bin/bash

# STATUS=$(pgrep -x "Cloudflare WARP" && pgrep -x "CloudflareWARP")

# if [ "$STATUS" = "" ]; then
#     sketchybar --set cfwarp icon.color=0xffff9500
#     sleep 0.37
#     open -a "Cloudflare WARP"
# else
#     sketchybar --set cfwarp icon.color=0xff4e4e4e
#     sleep 0.37
#     killall "Cloudflare WARP" &> /dev/null
#     killall "CloudflareWARP" &> /dev/null
# fi

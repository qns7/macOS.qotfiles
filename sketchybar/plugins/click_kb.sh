#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_kb — keyboard cleaning mode on/off (the "KC" item).
#
# On:  orange; quit Mouseless, switch Karabiner to its empty "OFF" profile,
#      open KeyboardCleanTool (blocks all keys so the keyboard can be wiped).
# Off: quit KeyboardCleanTool, make sure caps lock is off, back to the "q"
#      profile, restart Karabiner's user agent and Mouseless; red for ~5 s,
#      then dim again.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

KARABINER_CLI=/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli   # moved into the app bundle by a Karabiner update

if ! pgrep -x KeyboardCleanTool > /dev/null; then
    sketchybar --set kb icon.color="$COLOR_ACTIVE"
    sleep 0.37
    killall mouseless
    "$KARABINER_CLI" --select-profile 'OFF'
    open -a "KeyboardCleanTool"
else
    osascript -e 'tell application "KeyboardCleanTool" to quit'
    "$HOME/Developer/APPS/capslock_off/capslock_off"   # built from tools/capslock_off
    "$KARABINER_CLI" --select-profile 'q'
    sketchybar --set kb icon.color="$COLOR_ALERT"
    launchctl kickstart -k "gui/$(id -u)/org.pqrs.service.agent.karabiner_console_user_server"
    open -a "mouseless"
    sleep 4.9
    sketchybar --set kb icon.color="$COLOR_DIM"
fi

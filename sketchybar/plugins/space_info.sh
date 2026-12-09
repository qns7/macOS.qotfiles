#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# space_info — left of the bar: which display, which space, how busy.
#
#   icon   􁈸 built-in display focused, 􀢹 external
#   label  <spaces on this display>.<current space>:<windows>.<apps>:
#          (numbers above 9 as letters: 10 = A, 11 = B, …)
#   colour orange = a native-fullscreen space exists,
#          dim    = there are empty spaces (alt + cmd - d removes them)
#
# Sticky windows, tooltips and Shottr are not counted. A display's only space
# doesn't count as "empty" (it can't be removed). Also keeps the bar on the
# built-in display.
#
# Runs on: display_change, space_change, space_windows_change
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

SPACES=$(yabai -m query --spaces)
DISPLAYS=$(yabai -m query --displays)
ALL_WINDOWS=$(yabai -m query --windows)
WINDOWS_CURRENT_SPACE=$(yabai -m query --windows --space)

# ── windows that don't count ────────────────────────────────────────────────
IGNORED_APPS='["shottr"]'
IGNORED_IDS=$(jq -c --argjson ignore "$IGNORED_APPS" '[.[] | select(.["is-sticky"] or .role == "AXHelpTag" or ((.app | ascii_downcase) as $a | ($ignore | index($a)) != null)) | .id]' <<< "$ALL_WINDOWS")
FILTERED_WINDOWS=$(jq -c --argjson ignore "$IGNORED_APPS" 'map(select(.["is-minimized"] == false and .["is-hidden"] == false and (.["is-sticky"] | not) and .role != "AXHelpTag" and ((.app | ascii_downcase) as $a | ($ignore | index($a)) == null)))' <<< "$WINDOWS_CURRENT_SPACE")

# keep the bar on the built-in display
INDEX_BUILTIN_DISPLAY=$(jq -r --arg uuid "$BUILTIN_DISPLAY_UUID" '.[] | select(.uuid == $uuid) | .index' <<< "$DISPLAYS")
sketchybar --bar display="$INDEX_BUILTIN_DISPLAY"

# ── counts ──────────────────────────────────────────────────────────────────
SUM_FULLSCREENS=$(jq '[.[] | select(.["is-native-fullscreen"] == true)] | length' <<< "$SPACES")
CURRENT_DISPLAY=$(jq '.[] | select(.["has-focus"] == true)' <<< "$DISPLAYS")
SUM_SPACES_CURRENT_DISPLAY=$(jq '.spaces | length' <<< "$CURRENT_DISPLAY")
CURRENT_SPACE=$(jq '.[] | select(.["has-focus"] == true) | .index' <<< "$SPACES")
CURRENT_SPACE_CURRENT_DISPLAY=$(jq --argjson space "$CURRENT_SPACE" '.spaces | index($space) + 1' <<< "$CURRENT_DISPLAY")
SUM_WINDOWS_CURRENT_SPACE=$(jq 'length' <<< "$FILTERED_WINDOWS")
SUM_APPS_CURRENT_SPACE=$(jq '[.[] | .app | ascii_downcase] | unique | length' <<< "$FILTERED_WINDOWS")

# empty spaces, minus each display's only space
SUM_EMPTY_SPACES=$(jq --argjson ign "$IGNORED_IDS" '[.[] | select((.windows - $ign) == [])] | length' <<< "$SPACES")
SUM_ONLY_SPACES_EMPTY=$(jq --argjson ign "$IGNORED_IDS" '[group_by(.display)[] | select(length == 1)[] | select((.windows - $ign) == [])] | length' <<< "$SPACES")
REMOVABLE_EMPTY_SPACES=$(( SUM_EMPTY_SPACES - SUM_ONLY_SPACES_EMPTY ))

# ── draw ────────────────────────────────────────────────────────────────────
# one character per number: 0–9, then A = 10, B = 11, …
one_char() {
    if (( $1 > 9 )); then
        echo "$1" | awk '{ printf("%c\n", $1 + 55) }'
    else
        echo "$1"
    fi
}

FOCUSED_DISPLAY_UUID=$(jq -r '.[] | select(.["has-focus"] == true) | .uuid' <<< "$DISPLAYS")
DISPLAY_ICON=$( [[ "$FOCUSED_DISPLAY_UUID" == "$BUILTIN_DISPLAY_UUID" ]] && echo "􁈸" || echo "􀢹" )

if (( SUM_FULLSCREENS > 0 )); then
    ICON_COLOR=$COLOR_ACTIVE
elif (( REMOVABLE_EMPTY_SPACES > 0 )); then
    ICON_COLOR=$COLOR_DIM
else
    ICON_COLOR=$COLOR_TEXT
fi

sketchybar --set space_info icon="$DISPLAY_ICON" \
                            label="$(one_char "$SUM_SPACES_CURRENT_DISPLAY").$(one_char "$CURRENT_SPACE_CURRENT_DISPLAY"):$(one_char "$SUM_WINDOWS_CURRENT_SPACE").$(one_char "$SUM_APPS_CURRENT_SPACE"):" \
                            icon.color="$ICON_COLOR"

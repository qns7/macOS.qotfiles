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

DISPLAYS=$(yabai -m query --displays)
# yabai restarting: keep the last drawn state instead of blanking the item
[[ -n "$DISPLAYS" ]] || exit 0

# Keep the bar on the built-in display before checking focus/spaces: during a
# display switch (e.g. external monitor switching to Xbox) yabai can briefly
# report no focused display/space while the built-in index has already flipped
# between 2 and 1.
BUILTIN_INDEX=$(jq -r --arg builtin "$BUILTIN_DISPLAY_UUID" \
    '[.[] | select(.uuid == $builtin) | .index][0] // empty' <<< "$DISPLAYS")
[[ -n "$BUILTIN_INDEX" ]] && sketchybar --bar display="$BUILTIN_INDEX"

SPACES=$(yabai -m query --spaces)
ALL_WINDOWS=$(yabai -m query --windows)
WINDOWS_CURRENT_SPACE=$(yabai -m query --windows --space)
[[ -n "$SPACES" && -n "$ALL_WINDOWS" && -n "$WINDOWS_CURRENT_SPACE" ]] || exit 0

# ── count everything in one jq pass ─────────────────────────────────────────
# Windows that don't count: sticky ones, tooltips (AXHelpTag) and Shottr.
# A display's only space doesn't count as "empty" (it can't be removed).
# Numbers above 9 become letters (10 = A, 11 = B, …) so each fits one character.
# Fields are joined with \x1f, not tabs: tab is whitespace to `read`, so an
# empty field would shift all the others.
IFS=$'\x1f' read -r DISPLAY_ICON LABEL FULLSCREENS REMOVABLE_EMPTY < <(
    jq -nr --argjson spaces "$SPACES" --argjson displays "$DISPLAYS" \
           --argjson all "$ALL_WINDOWS" --argjson here "$WINDOWS_CURRENT_SPACE" \
           --arg builtin "$BUILTIN_DISPLAY_UUID" '
        def one_char: if . > 9 then [. + 55] | implode else tostring end;
        ["shottr"] as $ignore
        | def ignored: ."is-sticky" or .role == "AXHelpTag" or ((.app | ascii_downcase) as $a | ($ignore | index($a)) != null);
        ([$all[] | select(ignored) | .id]) as $ign
        | ($here | map(select(."is-minimized" == false and ."is-hidden" == false and (ignored | not)))) as $windows
        | ($displays[] | select(."has-focus" == true)) as $display
        | ($spaces[] | select(."has-focus" == true) | .index) as $space
        | ([$spaces[] | select((.windows - $ign) == [])] | length) as $empty
        | ([$spaces | group_by(.display)[] | select(length == 1)[] | select((.windows - $ign) == [])] | length) as $only_empty
        | [ (if $display.uuid == $builtin then "􁈸" else "􀢹" end),
            "\($display.spaces | length | one_char).\(($display.spaces | index($space)) + 1 | one_char):\($windows | length | one_char).\([$windows[].app | ascii_downcase] | unique | length | one_char):",
            ([$spaces[] | select(."is-native-fullscreen" == true)] | length),
            ($empty - $only_empty)
          ] | map(tostring) | join("\u001f")') || exit 0
# no focused display / space for a moment (Mission Control, wake, display
# change): jq prints nothing — keep the last drawn state
[[ -n "$LABEL" ]] || exit 0

# ── draw ────────────────────────────────────────────────────────────────────
if (( FULLSCREENS > 0 )); then
    ICON_COLOR=$COLOR_ACTIVE
elif (( REMOVABLE_EMPTY > 0 )); then
    ICON_COLOR=$COLOR_DIM
else
    ICON_COLOR=$COLOR_TEXT
fi

sketchybar --set space_info icon="$DISPLAY_ICON" \
                            label="$LABEL" \
                            icon.color="$ICON_COLOR"

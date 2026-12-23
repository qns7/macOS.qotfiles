#!/bin/bash
# ai — AI agent status (default: C:1:2:3:G) left of the mail envelope.
# Clicking any glyph or colon (or pressing ctrl + shift + cmd - a) opens the
# floating ai_panel dropdown directly beneath C:1:2:3:G on the built-in display
# (even when focus and pointer are on an external monitor).
#
# Which agents appear (left-to-right) is controlled by AI_BAR_AGENTS in
# lib/common.sh (default: "cl x1 x2 x3 ag"). Right items are added right-to-left:
#   C:1:2:3:G _ ✉
#
# Colours (independent per agent):
#   red          5h and/or 7d limit reached (0%, overrides even working/closed)
#   yellow       waiting on your input / approval
#   blue         working
#   dark-orange  0% < left <= 5% (overrides idle/closed)
#   orange       5% < left <= 10% (overrides idle/closed)
#   mid-grey     app open, idle / done
#   dark-grey    app closed
# Weight & line decoration:
#   Bold                         app open with an active sub / quota
#   Regular                      app closed, or free / no active CLI sub
#   underline (2 px, y=-10)      weekly (7d) window is the low / depleted limit

# shellcheck disable=SC2206  # intentional word split of space-separated AI_BAR_AGENTS
_AI_AGENTS=(${AI_BAR_AGENTS:-cl x1 x2 x3 ag})
_AI_COUNT=${#_AI_AGENTS[@]}
_AI_CTRL="ai_${_AI_AGENTS[0]}"

# separator "_" between the rightmost agent and the mail envelope
sketchybar --add item ai_sep right \
           --set ai_sep icon="_" \
                        icon.color="$COLOR_DIM" \
                        icon.width=21 \
                        icon.align=center \
                        icon.y_offset=0 \
                        updates=off

# Add agent labels right-to-left so they read in AI_BAR_AGENTS order left-to-right
for (( _i = _AI_COUNT - 1; _i >= 0; _i-- )); do
    _key="${_AI_AGENTS[_i]}"
    _item="ai_${_key}"
    case "$_key" in
        cl) _glyph="C" ;;
        x1) _glyph="1" ;;
        x2) _glyph="2" ;;
        x3) _glyph="3" ;;
        ag) _glyph="G" ;;
        *)  continue ;;
    esac

    _extra=(
        click_script="$PLUGIN_DIR/click_ai.sh toggle"
        icon="$_glyph"
        icon.color="$COLOR_DIM"
        icon.font.family="SF Mono"
        icon.font.style="Regular"
        icon.width=12
        icon.y_offset=0
        background.drawing=off
        background.color="$COLOR_DIM"
        background.height=2
        background.y_offset=0
    )
    if [[ "$_item" == "$_AI_CTRL" ]]; then
        _extra+=(script="$PLUGIN_DIR/ai.sh" update_freq=10)
    else
        _extra+=(updates=off)
    fi

    sketchybar --add item "$_item" right \
               --set "$_item" "${_extra[@]}"

    if [[ "$_item" == "$_AI_CTRL" ]]; then
        sketchybar --subscribe "$_item" apps_changed ai_status front_app_switched system_woke
    fi

    if (( _i > 0 )); then
        sketchybar --add item "ai_sep_${_i}" right \
                   --set "ai_sep_${_i}" click_script="$PLUGIN_DIR/click_ai.sh toggle" \
                                        icon=":" \
                                        icon.color="$COLOR_DIM" \
                                        icon.width=10 \
                                        icon.y_offset=0 \
                                        updates=off
    fi
done

unset _AI_AGENTS _AI_COUNT _AI_CTRL _i _key _item _glyph _extra

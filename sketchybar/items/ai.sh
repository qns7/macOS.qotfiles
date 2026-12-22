#!/bin/bash
# ai — AI agent status (default: CL:X1:X2:AG) left of the mail envelope, with a
# shared dropdown popup showing 5h / 7d remaining quotas, reset times, live
# activity, pace warnings, Antigravity 3P pool, and Codex banked resets.
#
# Which agents appear (left-to-right) is controlled by AI_BAR_AGENTS in
# lib/common.sh (default: "cl x1 x2 ag"). Right items are added right-to-left:
#   CL:X1:X2:AG _ ✉
#
# Colours (independent per agent):
#   blue      working
#   yellow    waiting on your input / approval
#   mid-grey  app open, idle / done
#   dark-grey app closed
#   red       5h and/or 7d limit reached (overrides even closed)
# Strikethrough (2 px line like VPN) appears automatically when an account has
# no active CLI subscription and clears on its own if signed in later.

# shellcheck disable=SC2206  # intentional word split of space-separated AI_BAR_AGENTS
_AI_AGENTS=(${AI_BAR_AGENTS:-cl x1 x2 ag})
_AI_COUNT=${#_AI_AGENTS[@]}
if (( _AI_COUNT >= 2 )); then
    _AI_ANCHOR="ai_${_AI_AGENTS[1]}"
else
    _AI_ANCHOR="ai_${_AI_AGENTS[0]}"
fi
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
        cl) _glyph="CL" ;;
        x1) _glyph="X1" ;;
        x2) _glyph="X2" ;;
        ag) _glyph="AG" ;;
        *)  continue ;;
    esac

    _extra=(
        click_script="$PLUGIN_DIR/click_ai.sh toggle"
        icon="$_glyph"
        icon.color="$COLOR_DIM"
        icon.font.family="SF Mono"
        icon.font.style="Medium"
        icon.width=25
        icon.align=center
        icon.y_offset=0
        background.drawing=off
        background.color="$COLOR_DIM"
        background.height=2
        background.y_offset=0
    )
    if [[ "$_item" == "$_AI_ANCHOR" ]]; then
        _extra+=(
            popup.align=center
            popup.y_offset=6
            popup.background.color=0xf2111111
            popup.background.border_color=0xff333333
            popup.background.border_width=1
            popup.background.corner_radius=10
            popup.background.drawing=on
        )
    fi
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
                   --set "ai_sep_${_i}" icon=":" \
                                        icon.color="$COLOR_DIM" \
                                        icon.width=10 \
                                        icon.y_offset=0 \
                                        updates=off
    fi
done

# ── shared popup rows (anchored on popup.$_AI_ANCHOR) ────────────────────────
AI_POPUP_ROW=(
    icon.font="SF Mono:Medium:13.0"
    icon.padding_left=12
    icon.padding_right=8
    icon.y_offset=0
    label.font="SF Mono:Regular:13.0"
    label.color="$COLOR_TEXT"
    label.padding_right=14
    y_offset=0
    background.height=26
    updates=off
)

AI_POPUP_META=(
    icon.drawing=off
    label.font="SF Mono:Regular:11.5"
    label.color="$COLOR_IDLE"
    label.padding_left=26
    label.padding_right=14
    y_offset=0
    background.height=20
    drawing=off
    updates=off
)

sketchybar --add item ai.popup.header "popup.${_AI_ANCHOR}" \
           --set ai.popup.header icon=" " \
                                 icon.font="SF Mono:Medium:13.0" \
                                 icon.padding_left=12 \
                                 icon.padding_right=8 \
                                 icon.y_offset=0 \
                                 label="  AGENT        STATE   5h left            7d left" \
                                 label.font="SF Mono:Medium:13.0" \
                                 label.color="$COLOR_DIM" \
                                 label.padding_right=14 \
                                 y_offset=0 \
                                 background.height=24 \
                                 updates=off

for _key in "${_AI_AGENTS[@]}"; do
    case "$_key" in
        cl) _click="claude"; _init="  Claude        OFF   · loading…" ;;
        x1) _click="x1";     _init="▸ Codex 1       OFF   · loading…" ;;
        x2) _click="x2";     _init="  Codex 2       OFF   · loading…" ;;
        ag) _click="ag";     _init="  Antigravity   OFF   · loading…" ;;
        *)  continue ;;
    esac
    sketchybar --add item "ai.popup.${_key}" "popup.${_AI_ANCHOR}" \
               --set "ai.popup.${_key}" "${AI_POPUP_ROW[@]}" \
                                        icon="●" icon.color="$COLOR_DIM" \
                                        label="$_init" \
                                        click_script="$PLUGIN_DIR/click_ai.sh ${_click}" \
               --add item "ai.popup.${_key}_meta" "popup.${_AI_ANCHOR}" \
               --set "ai.popup.${_key}_meta" "${AI_POPUP_META[@]}"
done

sketchybar --add item ai.popup.footer "popup.${_AI_ANCHOR}" \
           --set ai.popup.footer icon.drawing=off \
                                 label="↻ Refresh  ·  fetching…" \
                                 label.font="SF Mono:Regular:11.5" \
                                 label.color="$COLOR_DIM" \
                                 label.padding_left=12 \
                                 label.padding_right=14 \
                                 y_offset=0 \
                                 background.height=24 \
                                 click_script="$PLUGIN_DIR/click_ai.sh refresh" \
                                 updates=off

unset _AI_AGENTS _AI_COUNT _AI_ANCHOR _AI_CTRL _i _key _item _glyph _extra _click _init

#!/bin/bash
# ai — AI agent status (default: C:1:2:G) left of the mail envelope, with a
# shared dropdown popup showing 5h / 7d remaining quotas, reset times, live
# activity, pace warnings, Antigravity 3P pool, and Codex banked resets.
#
# Which agents appear (left-to-right) is controlled by AI_BAR_AGENTS in
# lib/common.sh (default: "cl x1 x2 ag"). Right items are added right-to-left:
#   C:1:2:G _ ✉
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
        cl) _glyph="C" ;;
        x1) _glyph="1" ;;
        x2) _glyph="2" ;;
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
    if [[ "$_item" == "$_AI_ANCHOR" ]]; then
        _extra+=(
            popup.align=center
            popup.height=0
            popup.y_offset=6
            popup.blur_radius=24
            popup.background.color=0xe8111111
            popup.background.border_color=0xff3a3a3a
            popup.background.border_width=1
            popup.background.corner_radius=12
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
# popup.height=0 + transparent per-item background.height gives exact vertical
# rhythm per row (compact meta sub-lines, crisp 1 px dividers, no 39 px gaps).
# Labels never start with leading spaces (SketchyBar/CoreText clips right edges
# when leading spaces sit inside a dynamically sized label).
# Do NOT set icon.width on popup rows: SketchyBar places labels after the
# icon's actual glyph width + icon.padding_right, ignoring icon.width.
# Horizontal grid: ● (8.5 pt) at padding_left=12, padding_right=10 -> text at
# 30.5 pt; ↻ (10.5 pt) at padding_left=11, padding_right=9 -> centered with ●
# and text at 30.5 pt; header & meta use label.padding_left=31.
AI_POPUP_ROW=(
    icon.font="SF Mono:Medium:13.0"
    icon.padding_left=12
    icon.padding_right=10
    icon.y_offset=0
    label.font="Chivo Mono:Regular:16.0"
    label.color="$COLOR_TEXT"
    label.padding_left=0
    label.padding_right=16
    label.y_offset=0
    y_offset=0
    background.drawing=on
    background.color=0x00000000
    background.height=30
    updates=off
)

AI_POPUP_META=(
    icon.drawing=off
    label.font="Chivo Mono:Regular:13.5"
    label.color=0xff8a8a8a
    label.padding_left=31
    label.padding_right=16
    label.y_offset=3
    y_offset=0
    background.drawing=on
    background.color=0x00000000
    background.height=22
    drawing=off
    updates=off
)

AI_POPUP_SPACER=(
    icon.drawing=off
    label.drawing=off
    width=1
    y_offset=0
    background.drawing=on
    background.color=0x00000000
    updates=off
)

AI_POPUP_DIV=(
    icon.drawing=off
    label.drawing=off
    width=470
    y_offset=0
    background.drawing=on
    background.color=0xff2e2e2e
    background.height=1
    background.padding_left=12
    background.padding_right=12
    updates=off
)

sketchybar --add item ai.popup.pad_top "popup.${_AI_ANCHOR}" \
           --set ai.popup.pad_top "${AI_POPUP_SPACER[@]}" background.height=8 \
           --add item ai.popup.header "popup.${_AI_ANCHOR}" \
           --set ai.popup.header icon.drawing=off \
                                 label="AGENT          5H LEFT         7D LEFT" \
                                 label.font="Chivo Mono:Medium:16.0" \
                                 label.color=0xff737373 \
                                 label.padding_left=31 \
                                 label.padding_right=16 \
                                 label.y_offset=0 \
                                 y_offset=0 \
                                 background.drawing=on \
                                 background.color=0x00000000 \
                                 background.height=28 \
                                 updates=off \
           --add item ai.popup.div_top "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_top "${AI_POPUP_DIV[@]}" \
           --add item ai.popup.div_top_gap "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_top_gap "${AI_POPUP_SPACER[@]}" background.height=6

for _key in "${_AI_AGENTS[@]}"; do
    case "$_key" in
        cl) _click="claude"; _init="Claude         loading…" ;;
        x1) _click="x1";     _init="Codex 1        loading…" ;;
        x2) _click="x2";     _init="Codex 2        loading…" ;;
        ag) _click="ag";     _init="Antigravity    loading…" ;;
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

sketchybar --add item ai.popup.div_mid_gap1 "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_mid_gap1 "${AI_POPUP_SPACER[@]}" background.height=4 \
           --add item ai.popup.div_mid "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_mid "${AI_POPUP_DIV[@]}" \
           --add item ai.popup.div_mid_gap2 "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_mid_gap2 "${AI_POPUP_SPACER[@]}" background.height=4 \
           --add item ai.popup.storage_hdr "popup.${_AI_ANCHOR}" \
           --set ai.popup.storage_hdr icon="▾" \
                                      icon.font="SF Mono:Medium:13.0" \
                                      icon.color=0xff737373 \
                                      icon.padding_left=12 \
                                      icon.padding_right=10 \
                                      icon.y_offset=0 \
                                      label="STORAGE                            scanning…" \
                                      label.font="Chivo Mono:Medium:16.0" \
                                      label.color=0xff737373 \
                                      label.padding_left=0 \
                                      label.padding_right=16 \
                                      label.y_offset=0 \
                                      y_offset=0 \
                                      background.drawing=on \
                                      background.color=0x00000000 \
                                      background.height=28 \
                                      click_script="$PLUGIN_DIR/click_ai.sh storage" \
                                      updates=off

AI_POPUP_PROJ=(
    icon.drawing=off
    label.font="Chivo Mono:Regular:14.5"
    label.color="$COLOR_TEXT"
    label.padding_left=31
    label.padding_right=16
    label.y_offset=0
    y_offset=0
    background.drawing=on
    background.color=0x00000000
    background.height=24
    drawing=off
    updates=off
)

for _p in 0 1 2 3 4 5 6 7; do
    sketchybar --add item "ai.popup.proj_${_p}" "popup.${_AI_ANCHOR}" \
               --set "ai.popup.proj_${_p}" "${AI_POPUP_PROJ[@]}" \
                                           click_script="$PLUGIN_DIR/click_ai.sh proj_${_p}"
done

sketchybar --add item ai.popup.proj_more "popup.${_AI_ANCHOR}" \
           --set ai.popup.proj_more icon.drawing=off \
                                    label.font="Chivo Mono:Regular:13.5" \
                                    label.color=0xff8a8a8a \
                                    label.padding_left=31 \
                                    label.padding_right=16 \
                                    label.y_offset=0 \
                                    y_offset=0 \
                                    background.drawing=on \
                                    background.color=0x00000000 \
                                    background.height=22 \
                                    click_script="$PLUGIN_DIR/click_ai.sh proj_page" \
                                    drawing=off \
                                    updates=off \
           --add item ai.popup.caches_hdr "popup.${_AI_ANCHOR}" \
           --set ai.popup.caches_hdr icon="▸" \
                                     icon.font="SF Mono:Medium:12.0" \
                                     icon.color=0xff8a8a8a \
                                     icon.padding_left=31 \
                                     icon.padding_right=9 \
                                     icon.y_offset=0 \
                                     label.font="Chivo Mono:Regular:14.5" \
                                     label.color=0xff9a9a9a \
                                     label.padding_left=0 \
                                     label.padding_right=16 \
                                     label.y_offset=0 \
                                     y_offset=0 \
                                     background.drawing=on \
                                     background.color=0x00000000 \
                                     background.height=24 \
                                     click_script="$PLUGIN_DIR/click_ai.sh caches" \
                                     drawing=off \
                                     updates=off

AI_POPUP_CACHE=(
    icon.drawing=off
    label.font="Chivo Mono:Regular:14.5"
    label.color=0xff8a8a8a
    label.padding_left=48
    label.padding_right=16
    label.y_offset=0
    y_offset=0
    background.drawing=on
    background.color=0x00000000
    background.height=22
    drawing=off
    updates=off
)

for _ck in cl ag cx; do
    sketchybar --add item "ai.popup.cache_${_ck}" "popup.${_AI_ANCHOR}" \
               --set "ai.popup.cache_${_ck}" "${AI_POPUP_CACHE[@]}" \
                                             click_script="$PLUGIN_DIR/click_ai.sh cache_${_ck}"
done

sketchybar --add item ai.popup.div_bot_gap "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_bot_gap "${AI_POPUP_SPACER[@]}" background.height=6 \
           --add item ai.popup.div_bot "popup.${_AI_ANCHOR}" \
           --set ai.popup.div_bot "${AI_POPUP_DIV[@]}" \
           --add item ai.popup.footer "popup.${_AI_ANCHOR}" \
           --set ai.popup.footer icon="↻" \
                                 icon.font="SF Pro Text:Medium:15.0" \
                                 icon.color=0xff7a7a7a \
                                 icon.padding_left=11 \
                                 icon.padding_right=9 \
                                 icon.y_offset=0 \
                                 label="Refresh · fetching…" \
                                 label.font="Chivo Mono:Regular:13.5" \
                                 label.color=0xff7a7a7a \
                                 label.padding_left=0 \
                                 label.padding_right=16 \
                                 label.y_offset=0 \
                                 y_offset=0 \
                                 background.drawing=on \
                                 background.color=0x00000000 \
                                 background.height=32 \
                                 click_script="$PLUGIN_DIR/click_ai.sh refresh" \
                                 updates=off \
           --add item ai.popup.pad_bottom "popup.${_AI_ANCHOR}" \
           --set ai.popup.pad_bottom "${AI_POPUP_SPACER[@]}" background.height=6

unset _AI_AGENTS _AI_COUNT _AI_ANCHOR _AI_CTRL _i _key _item _glyph _extra _click _init _p _ck
unset AI_POPUP_ROW AI_POPUP_META AI_POPUP_SPACER AI_POPUP_DIV AI_POPUP_PROJ AI_POPUP_CACHE

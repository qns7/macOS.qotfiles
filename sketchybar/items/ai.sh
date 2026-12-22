#!/bin/bash
# ai — AI agent status (CL:X1:X2:AG) left of the mail envelope, with a shared
# dropdown popup showing 5h / 7d remaining quotas, reset times, live activity,
# pace warnings, Antigravity 3P pool, and Codex banked resets.
#
# Right items are added right-to-left, so this renders on screen as:
#   CL:X1:X2:AG _ ✉
#
# Colours (independent per agent):
#   blue      working
#   yellow    waiting on your input / approval
#   mid-grey  app open, idle / done
#   dark-grey app closed
#   red       5h and/or 7d limit reached (overrides even closed)

# separator "_" between AG and the mail envelope
sketchybar --add item ai_sep right \
           --set ai_sep icon="_" \
                        icon.color="$COLOR_DIM" \
                        icon.width=21 \
                        icon.align=center \
                        icon.y_offset=0 \
                        updates=off

# AG — Gemini Antigravity
sketchybar --add item ai_ag right \
           --set ai_ag click_script="$PLUGIN_DIR/click_ai.sh toggle" \
                       icon="AG" \
                       icon.color="$COLOR_DIM" \
                       icon.font.family="SF Mono" \
                       icon.font.style="Medium" \
                       icon.width=25 \
                       icon.align=center \
                       icon.y_offset=0 \
                       updates=off

sketchybar --add item ai_c2_sep right \
           --set ai_c2_sep icon=":" \
                           icon.color="$COLOR_DIM" \
                           icon.width=10 \
                           icon.y_offset=0 \
                           updates=off

# X2 — Codex secondary (@web)
sketchybar --add item ai_x2 right \
           --set ai_x2 click_script="$PLUGIN_DIR/click_ai.sh toggle" \
                       icon="X2" \
                       icon.color="$COLOR_DIM" \
                       icon.font.family="SF Mono" \
                       icon.font.style="Medium" \
                       icon.width=25 \
                       icon.align=center \
                       icon.y_offset=0 \
                       updates=off

sketchybar --add item ai_c1_sep right \
           --set ai_c1_sep icon=":" \
                           icon.color="$COLOR_DIM" \
                           icon.width=10 \
                           icon.y_offset=0 \
                           updates=off

# X1 — Codex primary (@gmx), also anchors the shared dropdown popup
sketchybar --add item ai_x1 right \
           --set ai_x1 click_script="$PLUGIN_DIR/click_ai.sh toggle" \
                       icon="X1" \
                       icon.color="$COLOR_DIM" \
                       icon.font.family="SF Mono" \
                       icon.font.style="Medium" \
                       icon.width=25 \
                       icon.align=center \
                       icon.y_offset=0 \
                       popup.align=center \
                       popup.y_offset=6 \
                       popup.background.color=0xf2111111 \
                       popup.background.border_color=0xff333333 \
                       popup.background.border_width=1 \
                       popup.background.corner_radius=10 \
                       popup.background.drawing=on \
                       updates=off

sketchybar --add item ai_cl_sep right \
           --set ai_cl_sep icon=":" \
                           icon.color="$COLOR_DIM" \
                           icon.width=10 \
                           icon.y_offset=0 \
                           updates=off

# CL — Claude, also owns the single fast-path controller script
sketchybar --add item ai_cl right \
           --set ai_cl script="$PLUGIN_DIR/ai.sh" \
                       click_script="$PLUGIN_DIR/click_ai.sh toggle" \
                       icon="CL" \
                       icon.color="$COLOR_DIM" \
                       icon.font.family="SF Mono" \
                       icon.font.style="Medium" \
                       icon.width=25 \
                       icon.align=center \
                       icon.y_offset=0 \
                       update_freq=10 \
           --subscribe ai_cl apps_changed ai_status front_app_switched system_woke

# ── shared popup rows (anchored on popup.ai_x1) ──────────────────────────────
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

sketchybar --add item ai.popup.header popup.ai_x1 \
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
                                 updates=off \
           --add item ai.popup.cl popup.ai_x1 \
           --set ai.popup.cl "${AI_POPUP_ROW[@]}" \
                             icon="●" icon.color="$COLOR_DIM" \
                             label="  Claude        OFF   · loading…" \
                             click_script="$PLUGIN_DIR/click_ai.sh claude" \
           --add item ai.popup.cl_meta popup.ai_x1 \
           --set ai.popup.cl_meta "${AI_POPUP_META[@]}" \
           --add item ai.popup.x1 popup.ai_x1 \
           --set ai.popup.x1 "${AI_POPUP_ROW[@]}" \
                             icon="●" icon.color="$COLOR_DIM" \
                             label="▸ Codex 1       OFF   · loading…" \
                             click_script="$PLUGIN_DIR/click_ai.sh x1" \
           --add item ai.popup.x1_meta popup.ai_x1 \
           --set ai.popup.x1_meta "${AI_POPUP_META[@]}" \
           --add item ai.popup.x2 popup.ai_x1 \
           --set ai.popup.x2 "${AI_POPUP_ROW[@]}" \
                             icon="●" icon.color="$COLOR_DIM" \
                             label="  Codex 2       OFF   · loading…" \
                             click_script="$PLUGIN_DIR/click_ai.sh x2" \
           --add item ai.popup.x2_meta popup.ai_x1 \
           --set ai.popup.x2_meta "${AI_POPUP_META[@]}" \
           --add item ai.popup.ag popup.ai_x1 \
           --set ai.popup.ag "${AI_POPUP_ROW[@]}" \
                             icon="●" icon.color="$COLOR_DIM" \
                             label="  Antigravity   OFF   · loading…" \
                             click_script="$PLUGIN_DIR/click_ai.sh ag" \
           --add item ai.popup.ag_meta popup.ai_x1 \
           --set ai.popup.ag_meta "${AI_POPUP_META[@]}" \
           --add item ai.popup.footer popup.ai_x1 \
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

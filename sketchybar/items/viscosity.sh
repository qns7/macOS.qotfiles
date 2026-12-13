#!/bin/bash
# viscosity — VPN (struck through: kept for nostalgia, no longer in use)

sketchybar --add item viscosity right \
           --set viscosity script="$PLUGIN_DIR/viscosity.sh" \
                           click_script="$PLUGIN_DIR/click_viscosity.sh" \
                           icon="VPN" \
                           icon.color="$COLOR_DIM" \
                           icon.font.family="SF Mono" \
                           icon.font.style="Medium" \
                           icon.width=34 \
                           icon.y_offset=0 \
                           background.drawing=on \
                           background.color="$COLOR_DIM" \
                           background.height=2 \
                           background.y_offset=0 \
           --subscribe viscosity apps_changed

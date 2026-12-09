#!/bin/bash
# radio — radio (switched off in sketchybarrc)

sketchybar --add item radio right \
           --set radio script="$PLUGIN_DIR/radio.sh" \
                       click_script="$PLUGIN_DIR/click_radio.sh" \
                       icon="􀪕" \
                       icon.font.size="16" \
                       icon.color="$COLOR_DIM" \
                       icon.font.family="SF Mono" \
                       icon.font.style="Medium" \
                       icon.width=23 \
                       icon.y_offset=0

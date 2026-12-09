#!/bin/bash
# kb — keyboard cleaning mode

sketchybar --add item kb q \
           --set kb script="$PLUGIN_DIR/kb.sh" \
                    click_script="$PLUGIN_DIR/click_kb.sh" \
                    icon="KC" \
                    icon.color="$COLOR_DIM" \
                    icon.width=21 \
                    icon.y_offset=0 \
           --subscribe kb apps_changed

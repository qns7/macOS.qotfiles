#!/bin/bash
# fn — F-keys mode

sketchybar --add item fn q \
           --set fn script="$PLUGIN_DIR/fn.sh" \
                    click_script="$PLUGIN_DIR/click_fn.sh" \
                    icon="XX" \
                    icon.color="$COLOR_DIM" \
                    icon.width=21 \
                    icon.y_offset=0

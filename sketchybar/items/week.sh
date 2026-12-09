#!/bin/bash
# week — calendar week

sketchybar --add item week right \
           --set week script="$PLUGIN_DIR/week.sh" \
                      click_script="$PLUGIN_DIR/click_week.sh" \
                      icon=":" \
                      icon.color="$COLOR_TEXT" \
                      icon.width=9 \
                      icon.y_offset=0 \
                      label.padding_left=2 \
                      label.width=24 \
                      label.y_offset=0 \
                      update_freq=120

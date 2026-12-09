#!/bin/bash
# date — date / time

sketchybar --add item date right \
           --set date script="$PLUGIN_DIR/date.sh"  \
                      click_script="$PLUGIN_DIR/click_date.sh" \
                      icon.width=57 \
                      icon.y_offset=0 \
                      label.width=22 \
                      label.color="$COLOR_TEXT" \
                      update_freq=120

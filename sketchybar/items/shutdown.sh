#!/bin/bash
# shutdown — shut-down button

sketchybar --add item shutdown center \
           --set shutdown click_script="$PLUGIN_DIR/click_shutdown.sh" \
                          icon=":shutdwn:" \
                          icon.color="$COLOR_DIM" \
                          icon.padding_right=8 \
                          icon.width=110 \
                          icon.align=right \
                          icon.y_offset=0 \
                          updates=off

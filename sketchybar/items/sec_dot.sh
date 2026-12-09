#!/bin/bash
# sec_dot — click target left of the week number (click = menu bar toggle)

sketchybar --add item sec_dot right \
           --set sec_dot icon="" \
                         click_script="$PLUGIN_DIR/click_week.sh" \
                         icon.width=7 \
                         icon.y_offset=0 \
                         updates=off

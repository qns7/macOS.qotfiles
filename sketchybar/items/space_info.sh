#!/bin/bash
# space_info — display / space / window counts (left)

sketchybar --add item space_info left \
           --set space_info script="$PLUGIN_DIR/space_info.sh" \
                            click_script="$HOME/bin/restart_helpers" \
                            icon.font.size="21" \
                            icon.width=24 \
                            icon.align=center \
                            label.color="$COLOR_TEXT" \
                            label.padding_left=10 \
                            label.width=102 \
           --subscribe space_info display_change space_change space_windows_change space_refresh apps_changed
# Trigger it with space_windows_change OR a yabai signal — both together didn't work.

#!/bin/bash
# audio — volume and output device

sketchybar --add item audio e \
           --set audio script="$PLUGIN_DIR/audio.sh" \
                       click_script="$PLUGIN_DIR/click_audio.sh" \
                       icon.padding_left=3 \
                       icon.width=37 \
                       icon.y_offset=0 \
                       label.font.family="SF Pro" \
                       label.font.style="Medium" \
                       label.padding_right=3 \
           --subscribe audio volume_change space_refresh   # space_refresh keeps the device name current

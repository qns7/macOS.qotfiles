#!/bin/bash
# elgato — Elgato Control Center (app "ControlCenter", menu bar only)

sketchybar --add item elgato right \
           --set elgato script="$PLUGIN_DIR/elgato.sh" \
                        click_script="$PLUGIN_DIR/click_elgato.sh" \
                        icon="ELG" \
                        icon.color="$COLOR_DIM" \
                        icon.font.family="SF Mono" \
                        icon.font.style="Medium" \
                        icon.width=34 \
                        icon.y_offset=0 \
           --subscribe elgato apps_changed

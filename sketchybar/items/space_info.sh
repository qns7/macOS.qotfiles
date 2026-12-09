#!/bin/bash

sketchybar --add item space_info left \
           --set space_info script="$PLUGIN_DIR/space_info.sh" \
                            click_script="/opt/homebrew/bin/skhd -k 'fn - y' && /opt/homebrew/bin/skhd -k 'ctrl + shift - m' && /bin/launchctl kickstart -k gui/$(id -u)/org.pqrs.service.agent.karabiner_console_user_server" \
                            icon.font.size="21" \
                            icon.width=24 \
                            icon.align=center \
                            label.color=$COLOR_TEXT \
                            label.padding_left=10 \
                            label.width=102 \
           --subscribe space_info display_change space_change space_windows_change
                       # space_windows_change
                       # + yabai signal - doesn't work both, just one

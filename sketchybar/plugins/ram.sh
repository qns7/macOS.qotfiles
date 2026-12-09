#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# ram — memory: "<swap>S.<ram>R"
#
#   swap  used swap in tenths of a GB, rounded up (12S = 1.2 GB)
#   ram   used memory in percent
#   colour by macOS memory pressure: normal / yellow (warn) / red (critical);
#   dim while Activity Monitor is open (click_ram.sh toggles it)
#
# Runs every 30 s and on system_woke.
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

SWAP="$(sysctl vm.swapusage | awk '{print $7}' | sed 's/M//' | awk '{gb = $1 / 1024; printf "%02d\n", (gb*10 == int(gb*10)) ? gb*10 : int(gb*10) + 1}')"
RAM="$(memory_pressure | grep "System-wide memory free percentage:" | awk '{ printf("%02.0f\n", 100-$5"%") }')"

if pgrep -xq "Activity Monitor"; then
    ICON_COLOR="icon.color=$COLOR_DIM"
else
    case "$(sysctl -n kern.memorystatus_vm_pressure_level)" in
        2) ICON_COLOR="icon.color=$COLOR_WARN" ;;    # warning
        4) ICON_COLOR="icon.color=$COLOR_ALERT" ;;   # critical
        *) ICON_COLOR="icon.color=$COLOR_TEXT" ;;    # normal
    esac
fi

sketchybar --set ram "$ICON_COLOR" icon="${SWAP}S.${RAM}R"

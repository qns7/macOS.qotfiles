#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# ai — updates C:1:2:3:G colours and open ai_panel dropdown via ~/bin/ai_usage.
#
# Runs every 10 s (fast local check) plus on apps_changed, ai_status (pushed by
# Claude Code / Antigravity hooks), system_woke, and front_app_switched (tracks
# last-used Codex profile when switching via AltTab / Dock).
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

case "${SENDER:-}" in
    front_app_switched)
        ai_usage click close
        exit 0
        ;;
    system_woke)
        ai_usage wake
        exit 0
        ;;
    forced)
        # sketchybar --reload / --update recreates ai_* items in default dim
        # state; force a bar redraw even if /tmp/ai_bar/last_render.sig matches.
        ai_usage tick --force-bar
        exit 0
        ;;
esac

ai_usage tick

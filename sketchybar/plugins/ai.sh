#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# ai — updates CL:X1:X2:AG colours and popup rows via ~/bin/ai_usage.
#
# Runs every 10 s (fast local check) plus on apps_changed, ai_status (pushed by
# Claude Code / Antigravity hooks), system_woke, and front_app_switched (auto-
# closes an open dropdown when you switch away).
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
esac

ai_usage tick

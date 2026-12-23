#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_ai — handles clicks on C:1:2:3:G (and rows inside ai_panel).
#
#   toggle (default)     open/close the ai_panel dropdown (and refresh if > 60 s old)
#   refresh              force a live quota + storage re-fetch immediately
#   claude / ag          close popup and focus/open Claude or Antigravity
#   x1 / x2 / x3         close popup and switch to Codex primary/secondary/tertiary
#   storage / caches     expand/collapse the storage section or agent cache list
#   proj_0..7 / proj_page / cache_cl|ag|cx   open project/cache in Finder or page
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

ai_usage click "${1:-toggle}"

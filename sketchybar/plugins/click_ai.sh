#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_ai — handles clicks on CL:X1:X2:AG and its popup rows.
#
#   toggle (default)  open/close the dropdown popup (and refresh if > 60 s old)
#   refresh           force a live quota re-fetch immediately
#   claude / ag       close popup and focus/open Claude or Antigravity
#   x1 / x2           close popup and switch to Codex primary / secondary
# ─────────────────────────────────────────────────────────────────────────────
source "$HOME/.config/lib/common.sh"

ai_usage click "${1:-toggle}"

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_badge — same as ctrl - b: open / focus Thunderbird (thunderbird_start).
# Called directly, not via skhd -k "ctrl - b": skhd ignores the keys it sends
# itself while a .blacklist app (iTerm2, Ghostty, …) is in front, and then
# ctrl + B went to that app instead.
# ─────────────────────────────────────────────────────────────────────────────
"$HOME/bin/thunderbird_start"

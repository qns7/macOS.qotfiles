#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_shutdown — open the macOS shut-down dialog, then press tab twice.
# ─────────────────────────────────────────────────────────────────────────────
osascript -e 'tell app "loginwindow" to «event aevtrsdn»'
sleep 0.73
skhd -k "tab"
skhd -k "tab"

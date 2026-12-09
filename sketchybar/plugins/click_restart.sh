#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# click_restart — open the macOS restart dialog, then press tab twice.
# ─────────────────────────────────────────────────────────────────────────────
osascript -e 'tell app "loginwindow" to «event aevtrrst»'
sleep 0.73
skhd -k "tab"
skhd -k "tab"

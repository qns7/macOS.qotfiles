#!/bin/zsh
# ─────────────────────────────────────────────────────────────────────────────
# yt-clip.sh — download the URL on the clipboard with yt-dlp in a new iTerm
#              window, which closes itself when done.
#
# `ytc` is a function in .zshrc (yt-dlp, best quality, to ~/Desktop).
#
# Bound to: ctrl + shift - y  (skhd/ctrl_hotkeys copies the browser URL first)
# ─────────────────────────────────────────────────────────────────────────────
osascript <<'OSA'
tell application "iTerm"
  activate
  set w to (create window with default profile)
  tell current session of w
    write text "ytc; { sleep 0.3; yabai -m window --focus mouse; } & disown; exit"
  end tell
end tell
OSA

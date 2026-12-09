#!/bin/zsh
osascript <<'OSA'
tell application "iTerm"
  activate
  set w to (create window with default profile)
  tell current session of w
    write text "ytc; { sleep 0.3; yabai -m window --focus mouse; } & disown; exit"
  end tell
end tell
OSA

# #!/bin/zsh
# export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
# url="$(pbpaste)"
# if yt-dlp -f "bv*+ba/b" -P ~/Desktop/ --cookies-from-browser firefox "$url"; then
#   osascript -e 'display notification "done" with title "yt-dlp"'
# else
#   osascript -e 'display notification "failed" with title "yt-dlp"'
# fi

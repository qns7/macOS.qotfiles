# main zsh settings, env in ~/.zprofile
# read second

HISTSIZE=100000
SAVEHIST=100000

# echo -n -e "\033]0;zsh.iTerm\007"

setopt PROMPT_SUBST


PROMPT='%F{white}%B[%b%f %F{208}%D{%H:%M:%S}%f %F{white}macBooq%f %U%F{217}%~%f%u%F{white} %B] %b$%f '
PROMPT_EOL_MARK=' ⮐'

export CLICOLOR=1
export LSCOLORS=dxfxcxdxbxegedabagacad

# export HOMEBREW_NO_INSTALL_UPGRADE_CONFIRM=1 # seems to not exist

eval "$(batman --export-env)"

# alias ccsetup="claude --resume f4991b44-2ec6-4acd-8097-d69367e86621" - doesn't work when terminal session is closed and reopened

unalias rm 2>/dev/null
# oc1() {
#   touch /tmp/.openclaw_running
#   nohup openclaw gateway run &>/tmp/openclaw.log &
#   disown
#   echo "🦞 Gateway started"
# }

oc0() {
  if [[ -f ~/.openclaw/.gateway.pid ]]; then
    kill "$(cat ~/.openclaw/.gateway.pid)" 2>/dev/null
    /bin/rm -f ~/.openclaw/.gateway.pid
  fi
  /bin/rm -f ~/.openclaw/.gateway_running
  echo "Gateway stopped"
}
# alias ochat="openclaw tui"

oc() {
  oc0
  _mem_diff=$(git -C ~/.openclaw/workspace diff MEMORY.md)
  if [[ -n "$_mem_diff" ]]; then
    echo "⚠️  MEMORY.md has uncommitted changes:"
    echo "$_mem_diff"
    echo ""
    read "?Commit and continue? [y/N] " _confirm
    [[ "$_confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; return 1; }
    git -C ~/.openclaw/workspace add MEMORY.md
    git -C ~/.openclaw/workspace commit -m "session update $(date +%Y-%m-%dT%H:%M)"
  fi
  touch ~/.openclaw/.gateway_running
  openclaw gateway run &>~/.openclaw/logs/gateway-session.log &
  echo $! > ~/.openclaw/.gateway.pid
  echo "🦞 Gateway started"
  openclaw tui
  oc0
}

fb() {
  oc0
  _mem_diff=$(git -C ~/.openclaw/workspace diff MEMORY.md)
  if [[ -n "$_mem_diff" ]]; then
    echo "⚠️  MEMORY.md has uncommitted changes:"
    echo "$_mem_diff"
    echo ""
    read "?Commit and continue? [y/N] " _confirm
    [[ "$_confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; return 1; }
    git -C ~/.openclaw/workspace add MEMORY.md
    git -C ~/.openclaw/workspace commit -m "session update $(date +%Y-%m-%dT%H:%M)"
  fi
  find /Volumes/macData/MyMusic -mindepth 2 -maxdepth 3 -type d \
    > /Volumes/macData/MyMusic/music_index.txt
  echo "🎵 Music index updated"
  touch ~/.openclaw/.gateway_running
  openclaw gateway run &>~/.openclaw/logs/gateway-session.log &
  echo $! > ~/.openclaw/.gateway.pid
  openclaw tui --session fb
  oc0
}

# oc() {
#   touch /tmp/.openclaw_running
#   openclaw gateway run &>/tmp/openclaw.log &
#   echo "🦞 Gateway started"
#   openclaw tui
#   oc0
# }

# # fb() {
# #   # Refresh music index
# #   find /Volumes/macData/MyMusic -mindepth 2 -maxdepth 3 -type d \
# #     > /Volumes/macData/MyMusic/music_index.txt
# #   echo "🎵 Music index updated"
# #   # Start gateway if not running, then open TUI on dedicated 'fb' session with Haiku
# #   touch /tmp/.openclaw_running
# #   openclaw gateway run &>/tmp/openclaw.log &
# # #  openclaw tui --session fb --message "/model anthropic/claude-haiku-4-5"
# #   oc0
# # }

# fb() {
#   find /Volumes/macData/MyMusic -mindepth 2 -maxdepth 3 -type d \
#     > /Volumes/macData/MyMusic/music_index.txt
#   echo "🎵 Music index updated"
#   touch /tmp/.openclaw_running
#   openclaw gateway run &>/tmp/openclaw.log &
#   openclaw tui --session fb
#   oc0
# }

alias rm="rm -i"

alias path='echo; tr ":" "\n" <<< "$PATH"; echo;'
alias ll="ls --color=auto -lah"

alias h="code ~/.zsh_history"
alias c="clear"
alias clean="mole clean"
alias t="tty-clock -c -C 7 -D" # "clear && sleep $(echo "1 - $(date +%s.%N | cut -d'.' -f2) / 1000000000" | bc -l) && tty-clock -c -s -C 7 -D" # -s
alias k="clear; cat ~/keyboard_info.txt"
alias a="clear; alias"
alias cal="clear; /opt/homebrew/opt/util-linux/bin/cal -m"
# alias b="macos_background_noise"
alias po="pydoro"
alias poda="cd ~/.local/pipx/venvs/pydoro; source ~/.local/pipx/venvs/pydoro/bin/activate"

alias ff="clear; fastfetch"
alias sf="sudo nano /etc/pam.d/sudo"
alias sv="sudo visudo"

alias s="source ~/.zshrc; clear"
alias m="cmatrix -a -b -u 3"
alias p="btop"

alias up="brewup"
alias uy='echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d " " -f 1) $(which yabai) --load-sa" | sudo tee /private/etc/sudoers.d/yabai; sleep 0.37; yabai --restart-service'

alias ug="cd ~/.config; git pull origin main; sleep 0.37; ~/bin/SYNC; sleep 0.37; git add skhd karabiner yabai sketchybar linearmouse btop bin_scripts zsh_configs .gitignore .gitleaks.toml githooks README.md readme_old25.md mouseless_gh-backup && git commit -m \"\$(date +'%Y-%m-%d %H:%M:%S')\" && git push origin main" # ; sleep 0.37; git pull origin main"
alias ugw='cd ~/qns7.github.io && git pull origin main && git add . && git commit -m "$(date +"%Y-%m-%d %H:%M:%S")" && git push origin main'
# alias ugw="cd ~/qns7.github.io; git pull origin main; git add .; git commit -m \"\$(date +'%Y-%m-%d %H:%M:%S')\"; git push origin main" # website-only alias, split out of the old combined ugw; uses ; not && between steps so a "nothing to commit" exit code (which git returns as non-zero) doesn't skip the push — the old combined version's && chain meant this could silently no-op depending on unrelated .config state
# alias ugw="cd ~/.config; git pull origin main; sleep 0.37; ~/bin/SYNC; sleep 0.37; git add skhd karabiner yabai sketchybar linearmouse btop bin_scripts zsh_configs .gitignore .gitleaks.toml githooks README.md readme_old25.md mouseless_gh-backup && git commit -m \"\$(date +'%Y-%m-%d %H:%M:%S')\" && git push origin main; cd ~/qns7.github.io && git pull origin main && git add . && git commit -m \"\$(date +'%Y-%m-%d %H:%M:%S')\" && git push origin main"
# alias pg="git pull origin main"

alias lun="launchctl unload ~/Library/LaunchAgents/com.q.custom_start.plist"
alias lre="launchctl remove ~/Library/LaunchAgents/com.q.custom_start.plist"
alias llo="launchctl load ~/Library/LaunchAgents/com.q.custom_start.plist"

alias yt='yt-dlp -S "vcodec:h264,res,acodec:m4a" -P ~/Desktop/ --cookies-from-browser firefox'
alias yta='yt-dlp -f "bv*+ba/b" -P ~/Desktop/ --cookies-from-browser firefox'

ytc() { yt-dlp -f "bv*+ba/b" -P ~/Desktop/ --cookies-from-browser firefox "$(pbpaste)"; }

# alias yt='yt-dlp -S "vcodec:h264,res,acodec:m4a" -P ~/Desktop/' # 'yt-dlp -f "bv*[ext=mp4]+ba[ext=m4a]/b[ext=mp4]/bv*+ba/b" -P ~/Desktop/' # QUICKLOOKable now! 
alias ip="echo \"LAN: \$(ipconfig getifaddr en7)\nWLN: \$(ipconfig getifaddr en0)\nNET: \$(curl -s -4 ifconfig.me)\""
alias st='clear; (while true; do for var in / - \\ \|; do echo -en "\r$var"; sleep .1; done; done & SPINNER_PID=$!; PYTHONWARNINGS="ignore" speedtest-cli --simple > /tmp/speedtest_output; kill $SPINNER_PID; wait $SPINNER_PID 2>/dev/null; echo -en "\r\033[K"; cat /tmp/speedtest_output; /bin/rm /tmp/speedtest_output)'
#                 while true; do for var in / - \\ \|; do echo -en "\r$var"; sleep .1; done; done

alias aw='yabai -m query --windows | jq ".[].app"' # or other yabai / sketchybar queries for debugging

alias fbplay='~/bin/foobar_play; sleep 0.1; skhd -k "ctrl - t"'

alias clipstrip='pbpaste | tr "\n" " " | sed "s/  */ /g" | pbcopy'

ct() {
    curl "cheat.sh/$1"
}
# wt() {
#     curl "wttr.in/$1"
# }

wth() {
  (
    local coords="${1:?usage: wth "lat,lon"}"
    local lat="${coords%%,*}"
    local lon="${coords##*,}"

    local current_hour
    current_hour=$(date +%H)
    current_hour=$((10#$current_hour))          # strip leading zero, avoid octal parsing

    local spinner_pid=""
    stop_spinner() {
      [[ -n "$spinner_pid" ]] && kill "$spinner_pid" 2>/dev/null && wait "$spinner_pid" 2>/dev/null
      spinner_pid=""
      echo -en "\r\033[K"
    }
    trap stop_spinner EXIT

    ( while true; do for c in / - \\ \|; do echo -en "\r$c"; sleep .1; done; done ) &
    spinner_pid=$!

    local raw
    raw=$(curl -sf --max-time 8 --retry 2 --retry-delay 1 --retry-connrefused \
      "https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&hourly=temperature_2m,precipitation,precipitation_probability,windspeed_10m,weathercode&timezone=auto&forecast_days=2")
    local curl_status=$?

    if [[ $curl_status -ne 0 || -z "$raw" ]]; then
      stop_spinner
      echo "wth: couldn't reach open-meteo (curl exit $curl_status)" >&2
      return 1
    fi

    if ! jq -e '.hourly.time and .hourly.temperature_2m' <<< "$raw" >/dev/null 2>&1; then
      stop_spinner
      echo "wth: unexpected response from open-meteo" >&2
      return 1
    fi

    local WEATHER_OUTPUT
    WEATHER_OUTPUT=$(jq -r --argjson start "$current_hour" '
      def wdesc:
        {
          "0":"Clear sky","1":"Mainly clear","2":"Partly cloudy","3":"Overcast",
          "45":"Fog","48":"Rime fog",
          "51":"Light drizzle","53":"Moderate drizzle","55":"Dense drizzle",
          "56":"Freezing drizzle","57":"Dense freezing drizzle",
          "61":"Slight rain","63":"Moderate rain","65":"Heavy rain",
          "66":"Freezing rain","67":"Heavy freezing rain",
          "71":"Slight snow","73":"Moderate snow","75":"Heavy snow","77":"Snow grains",
          "80":"Slight rain showers","81":"Moderate rain showers","82":"Violent rain showers",
          "85":"Slight snow showers","86":"Heavy snow showers",
          "95":"Thunderstorm","96":"Thunderstorm w/ hail","99":"Severe thunderstorm"
        }[tostring] // "Unknown";
      .hourly as $h |
      [range($start; $start + 24)]
      | map(select(. < ($h.time | length)))
      | map({
          time: $h.time[.],
          hour: ($h.time[.] | .[11:13] | tonumber),
          temp: $h.temperature_2m[.],
          wind: $h.windspeed_10m[.],
          precip: $h.precipitation[.],
          chance: $h.precipitation_probability[.],
          code: $h.weathercode[.]
        })
      | .[] | [
          (.hour | tostring | if length == 1 then "0" + . else . end) + ":00",
          (.temp | tostring) + "°C",
          (.wind | tostring) + " km/h",
          (.precip | tostring) + " mm",
          (.chance | tostring) + "%",
          (.code | wdesc)
        ] | @tsv
    ' <<< "$raw")

    stop_spinner

    if [[ -z "$WEATHER_OUTPUT" ]]; then
      echo "wth: no hourly data returned" >&2
      return 1
    fi

    local lines=()
    while IFS= read -r line; do
      lines+=("$line")
    done <<< "$WEATHER_OUTPUT"

    local widths=(0 0 0 0 0 0 0)
    local t tmp w p r desc
    for line in "${lines[@]}"; do
      IFS=$'\t' read -r t tmp w p r desc <<< "$line"
      (( ${#t}    > widths[1] )) && widths[1]=${#t}
      (( ${#tmp}  > widths[2] )) && widths[2]=${#tmp}
      (( ${#w}    > widths[3] )) && widths[3]=${#w}
      (( ${#p}    > widths[4] )) && widths[4]=${#p}
      (( ${#r}    > widths[5] )) && widths[5]=${#r}
      (( ${#desc} > widths[6] )) && widths[6]=${#desc}
    done

    for line in "${lines[@]}"; do
      IFS=$'\t' read -r t tmp w p r desc <<< "$line"
      printf "%*s | %*s | %*s | %*s | %*s | %-*s\n" \
        "${widths[1]}" "$t" \
        "${widths[2]}" "$tmp" \
        "${widths[3]}" "$w" \
        "${widths[4]}" "$p" \
        "${widths[5]}" "$r" \
        "${widths[6]}" "$desc"
    done
  )
}

# wt (home weather) and ww (wake-on-lan) live in ~/.zshrc.local — private, not synced













mdpdf() {
    pandoc "$1" \
        --from=markdown \
        --pdf-engine=xelatex \
        -V papersize=a4 \
        -V geometry:top=22mm,bottom=22mm,left=22mm,right=22mm \
        -V mainfont="Helvetica Neue" \
        -V monofont="Menlo" \
        -V fontsize=11pt \
        -V linestretch=1.15 \
        -V colorlinks=true \
        -V linkcolor=NavyBlue \
        -V urlcolor=NavyBlue \
        -o "${1%.md}.pdf"
}

# -V mainfont="Helvetica Neue" \
# -V mainfont="Noto Sans" \

















# wth() {
#   (
#     local location="${1:-}"
#     local current_hour
#     current_hour=$(date +%H)
#     current_hour=$(( current_hour - current_hour % 3 ))

#     local spinner_pid=""
#     trap '[[ -n "$spinner_pid" ]] && kill "$spinner_pid" 2>/dev/null; echo -en "\r\033[K"' EXIT

#     ( while true; do for c in / - \\ \|; do echo -en "\r$c"; sleep .1; done; done ) &
#     spinner_pid=$!

#     local raw
#     raw=$(curl -sf --max-time 8 --retry 2 --retry-delay 1 --retry-connrefused \
#       "https://wttr.in/${location}?format=j1&m")
#     if [[ $? -ne 0 || -z "$raw" ]]; then
#       echo "wth: couldn't reach wttr.in" >&2
#       return 1
#     fi

#     if ! jq -e '.weather[0].hourly and .weather[1].hourly' <<< "$raw" >/dev/null 2>&1; then
#       echo "wth: unexpected response from wttr.in" >&2
#       return 1
#     fi

#     local WEATHER_OUTPUT
#     WEATHER_OUTPUT=$(jq -r --argjson current_hour "$current_hour" '
#       .weather[0].hourly as $today |
#       .weather[1].hourly as $tomorrow |
#       ($today | map(select((.time | tonumber)/100 >= $current_hour))) +
#       ($tomorrow | map(select((.time | tonumber)/100 < $current_hour))) |
#       .[] | [
#         ( ((.time|tonumber)/100|floor|tostring) | if length == 1 then "0" + . else . end + ":00" ),
#         (.tempC + "°C"),
#         (.windspeedKmph + " km/h"),
#         (.precipMM + " mm"),
#         (.chanceofrain + "%"),
#         .weatherDesc[0].value
#       ] | @tsv
#     ' <<< "$raw")

#     if [[ -z "$WEATHER_OUTPUT" ]]; then
#       echo "wth: no hourly data returned" >&2
#       return 1
#     fi

#     local lines=()
#     while IFS= read -r line; do
#       lines+=("$line")
#     done <<< "$WEATHER_OUTPUT"

#     local widths=(0 0 0 0 0 0 0)
#     local t tmp w p r desc
#     for line in "${lines[@]}"; do
#       IFS=$'\t' read -r t tmp w p r desc <<< "$line"
#       (( ${#t}    > widths[1] )) && widths[1]=${#t}
#       (( ${#tmp}  > widths[2] )) && widths[2]=${#tmp}
#       (( ${#w}    > widths[3] )) && widths[3]=${#w}
#       (( ${#p}    > widths[4] )) && widths[4]=${#p}
#       (( ${#r}    > widths[5] )) && widths[5]=${#r}
#       (( ${#desc} > widths[6] )) && widths[6]=${#desc}
#     done

#     for line in "${lines[@]}"; do
#       IFS=$'\t' read -r t tmp w p r desc <<< "$line"
#       printf "%*s | %*s | %*s | %*s | %*s | %-*s\n" \
#         "${widths[1]}" "$t" \
#         "${widths[2]}" "$tmp" \
#         "${widths[3]}" "$w" \
#         "${widths[4]}" "$p" \
#         "${widths[5]}" "$r" \
#         "${widths[6]}" "$desc"
#     done
#   )
# }


# wth() {
#   (
#     current_hour=$(date +%H)
#     current_hour=$(( current_hour - current_hour % 3 ))
#     while true; do
#       for var in / - \\ \|; do echo -en "\r$var"; sleep .1; done
#     done & SPINNER_PID=$!
#     WEATHER_OUTPUT=$(curl -s "https://wttr.in/${1}?format=j1&m" | jq -r --argjson current_hour "$current_hour" '
#       .weather[0].hourly as $today |
#       .weather[1].hourly as $tomorrow |
#       ($today | map(select((.time | tonumber)/100 >= $current_hour))) +
#       ($tomorrow | map(select((.time | tonumber)/100 < $current_hour))) |
#       .[] | [
#         ( ((.time|tonumber)/100|floor|tostring) | if length == 1 then "0" + . else . end + ":00" ),  # padded time
#         (.tempC + "°C"),
#         (.windspeedKmph + " km/h"),
#         (.precipMM + " mm"),
#         (.chanceofrain + "%"),
#         .weatherDesc[0].value
#       ] | @tsv
#     ')
#     kill $SPINNER_PID 2>/dev/null
#     wait $SPINNER_PID 2>/dev/null
#     echo -en "\r\033[K"
#     lines=()
#     while IFS= read -r line; do
#       lines+=("$line")
#     done <<< "$WEATHER_OUTPUT"
#     widths=( 0 0 0 0 0 0 )
#     for line in "${lines[@]}"; do
#       IFS=$'\t' read -r t tmp w p r desc <<< "$line"
#       [[ ${#t}    -gt ${widths[1]} ]] && widths[1]=${#t}
#       [[ ${#tmp}  -gt ${widths[2]} ]] && widths[2]=${#tmp}
#       [[ ${#w}    -gt ${widths[3]} ]] && widths[3]=${#w}
#       [[ ${#p}    -gt ${widths[4]} ]] && widths[4]=${#p}
#       [[ ${#r}    -gt ${widths[5]} ]] && widths[5]=${#r}
#       [[ ${#desc} -gt ${widths[6]} ]] && widths[6]=${#desc}
#     done
#     for line in "${lines[@]}"; do
#       IFS=$'\t' read -r t tmp w p r desc <<< "$line"
#       printf "%*s | %*s | %*s | %*s | %*s | %-*s\n" \
#         "${widths[1]}" "$t" \
#         "${widths[2]}" "$tmp" \
#         "${widths[3]}" "$w" \
#         "${widths[4]}" "$p" \
#         "${widths[5]}" "$r" \
#         "${widths[6]}" "$desc"
#     done
#   )
# }

alias gc="ghostty +show-config --default --docs > ~/Shelf/ghostty_man_cfg.txt"

alias qu="cd ~/Qobuz-DL && git reset --hard HEAD && git pull origin main && echo '-------------------------------> update APP-ID, SECRET & TOKEN !!'"
# alias qs="cd ~/Qobuz-DL && npm audit fix && npm i && npm run dev" # sleep, close terminal, open http://localhost:3000 in firefox...
# alias qs='~/bin/update_qobuz_env && sleep 0.37 && CURRENT=$(npm -v) && LATEST=$(npm view npm version) && [ "$CURRENT" != "$LATEST" ] && npm install -g npm@latest; cd ~/Qobuz-DL && git restore package-lock.json && git pull && npm audit fix && npm i && npm run dev' # "cd ~/Qobuz-DL && git restore package-lock.json && git pull && npm audit fix && npm i && npm run dev" # sleep, close terminal, open http://localhost:3000 in firefox...

pcb() {
  mkdir -p print_ready
  for f in *.png; do
    magick "$f" \
      -background white -alpha remove -alpha off \
      -colorspace Gray \
      -auto-level \
      -negate \
      -threshold 50% \
      -colorspace sRGB \
      -type TrueColor \
      -depth 8 \
      "print_ready/$f"
  done
}

# qs() {
#     echo "Checking npm version..."
#     CURRENT=$(npm -v)
#     LATEST=$(npm view npm version)
#     if [ "$CURRENT" != "$LATEST" ]; then
#         echo "Updating npm from $CURRENT to $LATEST..."
#         npm install -g npm@latest
#     else
#         echo "npm is up to date ($CURRENT)."
#     fi
#     echo "Updating Qobuz credentials..."
#     ~/bin/update_qobuz_env
#     echo "Updating project repository..."
#     cd ~/Qobuz-DL
#     git restore package-lock.json
#     git pull
#     echo "Fixing vulnerabilities and installing dependencies..."
#     npm audit fix
#     npm install
#     echo "Starting development server..."
#     npm run dev
# }

# REMOVED THE CREDENTIALS UPDATING STUFF::

qs() {
    echo "Checking npm version..."
    CURRENT=$(npm -v)
    LATEST=$(npm view npm version)
    if [ "$CURRENT" != "$LATEST" ]; then
        echo "Updating npm from $CURRENT to $LATEST..."
        npm install -g npm@latest
    else
        echo "npm is up to date ($CURRENT)."
    fi
    echo "Updating project repository..."
    cd ~/Qobuz-DL || { echo "Directory ~/Qobuz-DL not found!"; return 1; }
    # Ensure .env exists
    if [ ! -f .env ]; then
        if [ -f .env.example ]; then
            cp .env.example .env
            echo ".env file created from .env.example."
        else
            echo "Warning: No .env or .env.example found."
        fi
    fi
    # Abort any unfinished merge
    if git merge --abort 2>/dev/null; then
        echo "Aborted unfinished merge."
    fi
    # Backup package.json and package-lock.json with timestamp
    TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
    if [ -f package.json ]; then
        cp package.json package.json.backup.$TIMESTAMP
        echo "Backed up package.json -> package.json.backup.$TIMESTAMP"
    fi
    if [ -f package-lock.json ]; then
        cp package-lock.json package-lock.json.backup.$TIMESTAMP
        echo "Backed up package-lock.json -> package-lock.json.backup.$TIMESTAMP"
    fi
    # Keep only latest 3 backups for each file
    for file in package.json package-lock.json; do
        backups=( $(ls -1t $file.backup.* 2>/dev/null) )
        if [ ${#backups[@]} -gt 3 ]; then
            old_backups=( "${backups[@]:3}" )
            for old in "${old_backups[@]}"; do
                rm -f "$old"
                echo "Deleted old backup $old"
            done
        fi
    done
    # Only reset the lockfile if it's actually in a conflicted/unmerged state
    # (previously this ran unconditionally, which discarded npm's resolved
    # lockfile from the prior run every single time — causing npm to
    # re-resolve and re-report the same "added/removed/changed" diff forever)
    if git status --porcelain package-lock.json 2>/dev/null | grep -q '^UU'; then
        git restore package-lock.json
        echo "package-lock.json was in a conflicted state — reset it."
    fi
    # Pull safely with merge
    git pull --no-rebase || {
        echo "Git pull failed. Resolve conflicts manually."
        return 1
    }
    echo "Installing dependencies..."
    npm install --no-audit || {
        echo "npm install failed. Regenerating lockfile..."
        rm -f package-lock.json
        npm install --no-audit
    }
    npm install-scripts approve fsevents @tsparticles/engine --silent 2>/dev/null
    echo "Fixing vulnerabilities..."
    npm audit fix
    REMAINING=$(npm audit --json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('metadata',{}).get('vulnerabilities',{}).get('total',0))" 2>/dev/null)
    if [ "${REMAINING:-0}" -gt 0 ] 2>/dev/null; then
        echo "Warning: $REMAINING vulnerabilities remain after audit fix (likely require a breaking/major version bump)."
        echo "Review with: npm audit"
        echo "  - To fix without a major bump (if transitive), consider adding an \"overrides\" entry in package.json."
        echo "  - To force the breaking fix, run manually: npm audit fix --force"
    else
        echo "No vulnerabilities found."
    fi
    echo "Starting development server..."
    npm run dev
}

# qs() {
#     echo "Checking npm version..."
#     CURRENT=$(npm -v)
#     LATEST=$(npm view npm version)
#     if [ "$CURRENT" != "$LATEST" ]; then
#         echo "Updating npm from $CURRENT to $LATEST..."
#         npm install -g npm@latest
#     else
#         echo "npm is up to date ($CURRENT)."
#     fi
#     echo "Updating Qobuz credentials..."
#     if [ -f ~/bin/update_qobuz_env ]; then
#         ~/bin/update_qobuz_env
#     else
#         echo "Warning: update_qobuz_env script not found."
#     fi
#     echo "Updating project repository..."
#     cd ~/Qobuz-DL || { echo "Directory ~/Qobuz-DL not found!"; return 1; }
#     # Ensure .env exists
#     if [ ! -f .env ]; then
#         if [ -f .env.example ]; then
#             cp .env.example .env
#             echo ".env file created from .env.example."
#         else
#             echo "Warning: No .env or .env.example found."
#         fi
#     fi
#     # Abort any unfinished merge
#     if git merge --abort 2>/dev/null; then
#         echo "Aborted unfinished merge."
#     fi
#     # Backup package.json and package-lock.json with timestamp
#     TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
#     if [ -f package.json ]; then
#         cp package.json package.json.backup.$TIMESTAMP
#         echo "Backed up package.json -> package.json.backup.$TIMESTAMP"
#     fi
#     if [ -f package-lock.json ]; then
#         cp package-lock.json package-lock.json.backup.$TIMESTAMP
#         echo "Backed up package-lock.json -> package-lock.json.backup.$TIMESTAMP"
#     fi
#     # Keep only latest 3 backups for each file
#     for file in package.json package-lock.json; do
#         backups=( $(ls -1t $file.backup.* 2>/dev/null) )
#         if [ ${#backups[@]} -gt 3 ]; then
#             old_backups=( "${backups[@]:3}" )
#             for old in "${old_backups[@]}"; do
#                 rm -f "$old"
#                 echo "Deleted old backup $old"
#             done
#         fi
#     done
#     # Only reset the lockfile if it's actually in a conflicted/unmerged state
#     # (previously this ran unconditionally, which discarded npm's resolved
#     # lockfile from the prior run every single time — causing npm to
#     # re-resolve and re-report the same "added/removed/changed" diff forever)
#     if git status --porcelain package-lock.json 2>/dev/null | grep -q '^UU'; then
#         git restore package-lock.json
#         echo "package-lock.json was in a conflicted state — reset it."
#     fi
#     # Pull safely with merge
#     git pull --no-rebase || {
#         echo "Git pull failed. Resolve conflicts manually."
#         return 1
#     }
#     echo "Installing dependencies..."
#     npm install --no-audit || {
#         echo "npm install failed. Regenerating lockfile..."
#         rm -f package-lock.json
#         npm install --no-audit
#     }
#     npm install-scripts approve fsevents @tsparticles/engine --silent 2>/dev/null
#     echo "Fixing vulnerabilities..."
#     npm audit fix
#     REMAINING=$(npm audit --json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('metadata',{}).get('vulnerabilities',{}).get('total',0))" 2>/dev/null)
#     if [ "${REMAINING:-0}" -gt 0 ] 2>/dev/null; then
#         echo "Warning: $REMAINING vulnerabilities remain after audit fix (likely require a breaking/major version bump)."
#         echo "Review with: npm audit"
#         echo "  - To fix without a major bump (if transitive), consider adding an \"overrides\" entry in package.json."
#         echo "  - To force the breaking fix, run manually: npm audit fix --force"
#     else
#         echo "No vulnerabilities found."
#     fi
#     echo "Starting development server..."
#     npm run dev
# }

# qs() {
#     echo "Checking npm version..."
#     CURRENT=$(npm -v)
#     LATEST=$(npm view npm version)
#     if [ "$CURRENT" != "$LATEST" ]; then
#         echo "Updating npm from $CURRENT to $LATEST..."
#         npm install -g npm@latest
#     else
#         echo "npm is up to date ($CURRENT)."
#     fi

#     echo "Updating Qobuz credentials..."
#     if [ -f ~/bin/update_qobuz_env ]; then
#         ~/bin/update_qobuz_env
#     else
#         echo "Warning: update_qobuz_env script not found."
#     fi

#     echo "Updating project repository..."
#     cd ~/Qobuz-DL || { echo "Directory ~/Qobuz-DL not found!"; return 1; }

#     # Ensure .env exists
#     if [ ! -f .env ]; then
#         if [ -f .env.example ]; then
#             cp .env.example .env
#             echo ".env file created from .env.example."
#         else
#             echo "Warning: No .env or .env.example found."
#         fi
#     fi

#     # Abort any unfinished merge
#     if git merge --abort 2>/dev/null; then
#         echo "Aborted unfinished merge."
#     fi

#     # Backup package.json and package-lock.json with timestamp
#     TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
#     if [ -f package.json ]; then
#         cp package.json package.json.backup.$TIMESTAMP
#         echo "Backed up package.json -> package.json.backup.$TIMESTAMP"
#     fi
#     if [ -f package-lock.json ]; then
#         cp package-lock.json package-lock.json.backup.$TIMESTAMP
#         echo "Backed up package-lock.json -> package-lock.json.backup.$TIMESTAMP"
#     fi

#     # Keep only latest 3 backups for each file
#     for file in package.json package-lock.json; do
#         backups=( $(ls -1t $file.backup.* 2>/dev/null) )
#         if [ ${#backups[@]} -gt 3 ]; then
#             old_backups=( "${backups[@]:3}" )
#             for old in "${old_backups[@]}"; do
#                 rm -f "$old"
#                 echo "Deleted old backup $old"
#             done
#         fi
#     done

#     # Reset lockfile to avoid npm parse errors
#     if [ -f package-lock.json ]; then
#         git restore package-lock.json
#     fi

#     # Pull safely with merge
#     git pull --no-rebase || {
#         echo "Git pull failed. Resolve conflicts manually."
#         return 1
#     }

#     echo "Installing dependencies..."
#     npm install --no-audit || {
#         echo "npm install failed. Regenerating lockfile..."
#         rm -f package-lock.json
#         npm install --no-audit
#     }

#     echo "Fixing vulnerabilities..."
#     npm audit fix
#     REMAINING=$(npm audit --json 2>/dev/null | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('metadata',{}).get('vulnerabilities',{}).get('total',0))" 2>/dev/null)
#     if [ "${REMAINING:-0}" -gt 0 ] 2>/dev/null; then
#         echo "Warning: $REMAINING vulnerabilities remain after audit fix (may require --force for breaking changes)."
#     else
#         echo "No vulnerabilities found."
#     fi

#     echo "Starting development server..."
#     npm run dev
# }

__case_clip() {
  local mode="$1"
  shift
  local input
  local output
  if [ -t 0 ]; then
    input="$*"
  else
    input="$(cat)"
  fi
  case "$mode" in
    upper)
      output="$(printf "%s" "$input" | tr '[:lower:]' '[:upper:]')"
      ;;
    lower)
      output="$(printf "%s" "$input" | tr '[:upper:]' '[:lower:]')"
      ;;
    *)
      printf "Invalid mode: %s\n" "$mode" >&2
      return 1
      ;;
  esac
  printf "%s\n" "$output"
  if command -v pbcopy >/dev/null 2>&1; then
    printf "%s" "$output" | pbcopy
  elif command -v wl-copy >/dev/null 2>&1; then
    printf "%s" "$output" | wl-copy
  elif command -v xclip >/dev/null 2>&1; then
    printf "%s" "$output" | xclip -selection clipboard
  else
    printf "Warning: no clipboard utility found\n" >&2
    return 1
  fi
}
upp(){ __case_clip upper "$@"; }
loww(){ __case_clip lower "$@"; }

# Created by `pipx` on 2025-05-06 15:57:21
export PATH="$PATH:/Users/q/.local/bin"

alias tb="toggle_brightness"
alias qaa="osascript ~/bin/quit_all_apps.applescript"

# export PATH="/opt/homebrew/opt/util-linux/bin:$PATH"
# export PATH="/opt/homebrew/opt/util-linux/sbin:$PATH"

# Added by LM Studio CLI (lms)
export PATH="$PATH:/Users/q/.lmstudio/bin"
# End of LM Studio CLI section

# OpenClaw Completion
autoload -Uz compinit && compinit -C 2>/dev/null

# Private, machine-specific settings (not synced to GitHub)
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

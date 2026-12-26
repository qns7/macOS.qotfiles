# ─────────────────────────────────────────────────────────────────────────────
# ~/.zshrc — interactive shell: prompt, aliases, functions.
#
# Environment for login shells (Homebrew, PATH) is in ~/.zprofile, which runs
# first. Private, machine-specific settings go in ~/.zshrc.local (never synced),
# loaded at the very end. This file is a link into ~/.config/zsh_configs/.
# ─────────────────────────────────────────────────────────────────────────────

# ── shell ────────────────────────────────────────────────────────────────────

HISTSIZE=100000
SAVEHIST=100000

setopt PROMPT_SUBST

PROMPT='%F{white}%B[%b%f %F{208}%D{%H:%M:%S}%f %F{white}macBooq%f %U%F{217}%~%f%u%F{white} %B] %b$%f '
PROMPT_EOL_MARK=' ⮐'

export CLICOLOR=1
export LSCOLORS=dxfxcxdxbxegedabagacad

eval "$(batman --export-env)"

# ── everyday aliases ─────────────────────────────────────────────────────────

unalias rm 2>/dev/null
alias rm="rm -i"
alias path='echo; tr ":" "\n" <<< "$PATH"; echo;'
alias ll="ls --color=auto -lah"
alias h="code ~/.zsh_history"
alias c="clear"
alias a="clear; alias"
alias s="source ~/.zshrc; clear"
alias clipstrip='pbpaste | tr "\n" " " | sed "s/  */ /g" | pbcopy'
alias cal="clear; /opt/homebrew/opt/util-linux/bin/cal -m"
alias t="tty-clock -c -C 7 -D"   # big clock
alias ff="clear; fastfetch"
alias m="cmatrix -a -b -u 3"
alias p="btop"
# clean — run `mole clean`, then print a read-only Time Machine backup &
# local-snapshot summary (works offline without mounting or sudo; leaves
# APFS local snapshots intact so unsynced snapshots and the delta baseline
# aren't lost).
_tm_status_line() {
  python3 - <<'PY'
import os, plistlib, re, subprocess
from datetime import datetime, timezone

plist_path = "/Library/Preferences/com.apple.TimeMachine.plist"
if not os.path.exists(plist_path):
    raise SystemExit(0)
try:
    with open(plist_path, "rb") as f:
        tm = plistlib.load(f)
except Exception:
    raise SystemExit(0)

dests = tm.get("Destinations") or []
if not dests:
    raise SystemExit(0)

last_ext = None
ref_snap = None
last_result = None
for d in dests:
    dates = d.get("SnapshotDates") or []
    if dates:
        dt = max(dates).replace(tzinfo=timezone.utc).astimezone()
        if last_ext is None or dt > last_ext:
            last_ext = dt
            last_result = d.get("RESULT")
            r = d.get("ReferenceLocalSnapshotDate")
            ref_snap = r.replace(tzinfo=timezone.utc).astimezone() if r else None

try:
    st = subprocess.run(["tmutil", "status"], capture_output=True, text=True, timeout=3).stdout
    running = bool(re.search(r'(?:^|\s)"?Running"?\s*=\s*1(?:\s*;|$)', st))
except Exception:
    running = False

snaps = []
try:
    out = subprocess.run(["tmutil", "listlocalsnapshotdates", "/"], capture_output=True, text=True, timeout=5).stdout
    for line in out.splitlines():
        line = line.strip()
        if re.fullmatch(r"\d{4}-\d{2}-\d{2}-\d{6}", line):
            snaps.append(datetime.strptime(line, "%Y-%m-%d-%H%M%S").astimezone())
except Exception:
    pass

parts = []
if running:
    parts.append("backup running")
if last_ext is not None:
    s = f"last external backup {last_ext.strftime('%Y-%m-%d %H:%M')}"
    if last_result not in (None, 0):
        s += f" (result {last_result})"
    parts.append(s)
else:
    parts.append("no completed external backup recorded")

n = len(snaps)
snap_word = "local snapshot" if n == 1 else "local snapshots"
cutoff = ref_snap or last_ext
if n == 0:
    parts.append("0 local snapshots")
elif running or cutoff is None:
    parts.append(f"{n} {snap_word}")
else:
    unsynced = sum(1 for dt in snaps if dt > cutoff)
    synced = n - unsynced
    if unsynced == 0:
        parts.append(f"{n} {snap_word} (all synced — baseline kept for fast diffs)")
    elif synced > 0:
        parts.append(f"{n} {snap_word} ({unsynced} unsynced, {synced} baseline)")
    else:
        parts.append(f"{n} {snap_word} ({unsynced} unsynced)")

print("Time Machine: " + " · ".join(parts))
PY
}

clean() {
  mole clean "$@"
  local rc=$?
  echo ""
  _tm_status_line
  return "$rc"
}
alias gc="ghostty +show-config --default --docs > ~/Shelf/ghostty_man_cfg.txt"
# alias up_fonts="brew upgrade --cask $(brew list --cask | grep '^font-')"
up_fonts() {
  local fonts
  fonts=("${(@f)$(brew list --cask | grep '^font-')}")
  [[ -n "${fonts[*]}" ]] && brew upgrade --cask --yes "${fonts[@]}"
}

# ── system and this setup ────────────────────────────────────────────────────

alias up="brewup"
alias sf="sudo nano /etc/pam.d/sudo"
alias sv="sudo visudo"
# uy — after a yabai upgrade: renew the sudo rule for its scripting addition
# (docs/sudoers.md). Checked with visudo before it goes in: a broken file in
# sudoers.d would break sudo altogether.
uy() {
    local y tmp
    y=$(command -v yabai) || { echo "uy: yabai not found" >&2; return 1; }
    tmp=$(mktemp)
    echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 "$y" | cut -d " " -f 1) $y --load-sa" > "$tmp"
    if sudo visudo -cf "$tmp" > /dev/null && sudo install -m 0440 -o root -g wheel "$tmp" /private/etc/sudoers.d/yabai; then
        rm -f "$tmp"; sleep 0.37; yabai --restart-service
    else
        rm -f "$tmp"; echo "uy: rule not valid — sudoers.d/yabai left as it was" >&2; return 1
    fi
}
alias ugw='cd ~/qns7.github.io && git pull origin main && git add . && git commit -m "$(date +"%Y-%m-%d %H:%M:%S")" && git push origin main'
alias lun="launchctl unload ~/Library/LaunchAgents/com.q.custom_start.plist"
alias lre="launchctl remove ~/Library/LaunchAgents/com.q.custom_start.plist"
alias llo="launchctl load ~/Library/LaunchAgents/com.q.custom_start.plist"
alias aw='yabai -m query --windows | jq ".[].app"'   # apps yabai sees (debugging)
alias tb="toggle_brightness"
alias qaa="osascript ~/bin/quit_all_apps.applescript"
# ug (commit + push this setup) is a script: ~/.config/bin_scripts/ug

# ── network ──────────────────────────────────────────────────────────────────

alias ip="echo \"LAN: \$(ipconfig getifaddr en7)\nWLN: \$(ipconfig getifaddr en0)\nNET: \$(curl -s -4 ifconfig.me)\""
# st (speed test): switched off — speedtest-cli is deprecated and no longer
# installed. If a speed test is needed again, look for a maintained
# alternative first (and adjust the command below to it).
# alias st='clear; (while true; do for var in / - \\ \|; do echo -en "\r$var"; sleep .1; done; done & SPINNER_PID=$!; PYTHONWARNINGS="ignore" speedtest-cli --simple > /tmp/speedtest_output; kill $SPINNER_PID; wait $SPINNER_PID 2>/dev/null; echo -en "\r\033[K"; cat /tmp/speedtest_output; /bin/rm /tmp/speedtest_output)'

ct() {
    curl "cheat.sh/$1"
}

# ── weather: wth "lat,lon" — hourly forecast for the next 24 h (open-meteo.com) ───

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
# wt = wth for home: defined in ~/.zshrc.local (private)

# ── audio, video, documents ──────────────────────────────────────────────────

alias yt='yt-dlp -S "vcodec:h264,res,acodec:m4a" -P ~/Desktop/ --cookies-from-browser firefox'
alias yta='yt-dlp -f "bv*+ba/b" -P ~/Desktop/ --cookies-from-browser firefox'
ytc() { yt-dlp -f "bv*+ba/b" -P ~/Desktop/ --cookies-from-browser firefox "$(pbpaste)"; }

# mdpdf <file.md> — Markdown to an A4 PDF next to it (pandoc + xelatex)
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

# pcb — black-and-white, print-ready copies of all PNGs here in ./print_ready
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

# ── pomodoro ─────────────────────────────────────────────────────────────────

alias po="pydoro"
alias poda="cd ~/.local/pipx/venvs/pydoro; source ~/.local/pipx/venvs/pydoro/bin/activate"

# ── OpenClaw: oc = gateway + chat, fb = same with the music index, oc0 = stop ───

oc0() {
  if [[ -f ~/.openclaw/.gateway.pid ]]; then
    kill "$(cat ~/.openclaw/.gateway.pid)" 2>/dev/null
    /bin/rm -f ~/.openclaw/.gateway.pid
  fi
  /bin/rm -f ~/.openclaw/.gateway_running
  echo "Gateway stopped"
}

# _openclaw_save_memory — if MEMORY.md has uncommitted changes, show them and
# commit them after asking. Returns 1 if you say no.
_openclaw_save_memory() {
  local mem_diff confirm
  mem_diff=$(git -C ~/.openclaw/workspace diff MEMORY.md)
  [[ -z "$mem_diff" ]] && return 0
  echo "⚠️  MEMORY.md has uncommitted changes:"
  echo "$mem_diff"
  echo ""
  read "?Commit and continue? [y/N] " confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo "Aborted."; return 1; }
  git -C ~/.openclaw/workspace add MEMORY.md
  git -C ~/.openclaw/workspace commit -m "session update $(date +%Y-%m-%dT%H:%M)"
}

# _openclaw_gateway_start — run the gateway in the background (PID in ~/.openclaw/.gateway.pid)
_openclaw_gateway_start() {
  touch ~/.openclaw/.gateway_running
  openclaw gateway run &>~/.openclaw/logs/gateway-session.log &
  echo $! > ~/.openclaw/.gateway.pid
}

oc() {
  oc0
  _openclaw_save_memory || return 1
  _openclaw_gateway_start
  echo "🦞 Gateway started"
  openclaw tui
  oc0
}

fb() {
  oc0
  _openclaw_save_memory || return 1
  find /Volumes/macData/MyMusic -mindepth 2 -maxdepth 3 -type d \
    > /Volumes/macData/MyMusic/music_index.txt
  echo "🎵 Music index updated"
  _openclaw_gateway_start
  openclaw tui --session fb
  oc0
}

# ── Qobuz-DL: qu = reset + update, qs = update + start the web app ───────────

alias qu="cd ~/Qobuz-DL && git reset --hard HEAD && git pull origin main && echo '-------------------------------> update APP-ID, SECRET & TOKEN !!'"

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

# ── text: upp / loww — upper- / lower-case the argument or stdin, also to the clipboard ───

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

# ── added by installers ──────────────────────────────────────────────────────

# pipx
export PATH="$PATH:$HOME/.local/bin"
# LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
# completion (OpenClaw)
autoload -Uz compinit && compinit -C 2>/dev/null

# ── private, machine-specific settings (not synced to GitHub) ────────────────

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

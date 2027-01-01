#!/bin/bash
# shellcheck disable=SC2034  # the constants below are used by the scripts that source this file
# ─────────────────────────────────────────────────────────────────────────────
# lib/common.sh — shared settings and helpers for bin_scripts and sketchybar.
#
# Load it at the top of a script with:
#     source "$HOME/.config/lib/common.sh"
#
# Everything machine-specific lives here, so a new monitor, a new Key Light
# address or a colour change is a one-line edit instead of a search through
# a dozen scripts.
# ─────────────────────────────────────────────────────────────────────────────

[[ -n "${_COMMON_SH_LOADED:-}" ]] && return 0   # already loaded
_COMMON_SH_LOADED=1

# ── PATH ─────────────────────────────────────────────────────────────────────
# skhd, Karabiner and launchd start scripts with a minimal PATH. Append
# Homebrew and ~/bin so plain `yabai`, `jq`, `cliclick`, ... always resolve.
for _dir in /opt/homebrew/bin /usr/local/bin "$HOME/bin"; do
    [[ ":$PATH:" == *":$_dir:"* ]] || PATH="$PATH:$_dir"
done
unset _dir
export PATH

# ── this machine ─────────────────────────────────────────────────────────────
BUILTIN_DISPLAY_UUID="37D8832A-2D66-02CA-B9F7-8F30A301B230"   # the MacBook's own screen
# The built-in screen's top strip is taken by the notch, menu bar and
# sketchybar, so its usable centre sits lower than its geometric centre.
BUILTIN_DISPLAY_Y_OFFSET=19
KEYLIGHT_URL="http://192.168.178.42:9123/elgato/lights"         # Elgato Key Light REST API
DESKLIGHT_APP_ID=com.q.DeskLight                                # our Key Light UI (tools/DeskLight)
# Elgato Control Center: since a recent update a menu-bar-only app named "ControlCenter" —
# same process name as macOS's own Control Center, so always match by path.
ELGATO_APP_ID=com.corsair.ControlCenter
ELGATO_APP_EXE="/Applications/ControlCenter.app/Contents/MacOS/ControlCenter"
DEEPL_APP_PATH="$HOME/Applications/DeepL.app"

# ── ChatGPT multi-profile (bin_scripts/chatgpt_switch, quit_script) ──────────
CHATGPT_APP_ID="com.openai.codex"
CHATGPT_APP_PATH="/Applications/ChatGPT.app"
: "${CHATGPT_PROFILES_DIR:=$HOME/Library/Application Support/Codex-Profiles}"
: "${CHATGPT_PRIMARY_CODEX_HOME:=$HOME/.codex}"
: "${CHATGPT_PRIMARY_USER_DATA:=$HOME/Library/Application Support/Codex}"
: "${CHATGPT_SECONDARY_CODEX_HOME:=$HOME/.codex-secondary}"
: "${CHATGPT_SECONDARY_USER_DATA:=$CHATGPT_PROFILES_DIR/secondary/user-data}"
: "${CHATGPT_TERTIARY_CODEX_HOME:=$HOME/.codex-tertiary}"
: "${CHATGPT_TERTIARY_USER_DATA:=$CHATGPT_PROFILES_DIR/tertiary/user-data}"

# chatgpt_pid_profile <pid> — print "tertiary" or "secondary" if <pid> (or a
# direct child) uses that profile's --user-data-dir, else "primary".
chatgpt_pid_profile() {
    local pid="$1" args
    [[ -n "$pid" ]] || { echo "primary"; return; }
    args=$(ps -axo pid=,ppid=,args= 2>/dev/null \
        | awk -v p="$pid" '$1 == p || $2 == p { sub(/^[[:space:]]*[0-9]+[[:space:]]+[0-9]+[[:space:]]+/, ""); print }')
    if [[ "$args" == *"--user-data-dir=$CHATGPT_TERTIARY_USER_DATA"* ]]; then
        echo "tertiary"
    elif [[ "$args" == *"--user-data-dir=$CHATGPT_SECONDARY_USER_DATA"* ]]; then
        echo "secondary"
    else
        echo "primary"
    fi
}

# chatgpt_save_active <primary|secondary|tertiary> — persist the last-active
# profile name outside the repo (plain label only, never credentials).
chatgpt_save_active() {
    case "$1" in
        primary|secondary|tertiary)
            mkdir -p "$CHATGPT_PROFILES_DIR" 2>/dev/null || return 1
            printf '%s\n' "$1" > "$CHATGPT_PROFILES_DIR/active"
            ;;
    esac
}

# ── AI bar agents (sketchybar/items/ai.sh, bin_scripts/ai_usage) ─────────────
# Space-separated order shown left-to-right on the bar: cl x1 x2 x3 ag
# Open accounts with an active sub/quota render Bold; closed or free/no-sub
# accounts render Regular. Remove a token to hide an agent completely.
: "${AI_BAR_AGENTS:=cl x1 x2 x3 ag}"
export AI_BAR_AGENTS

# ── colours (sketchybar format 0xAARRGGBB) ───────────────────────────────────
# Lower-case on purpose: `sketchybar --query` returns them like this, so they
# can be compared directly.
COLOR_TEXT=0xffc7c7c7     # normal text / "on"
COLOR_IDLE=0xff9a9a9a     # open and idle / done (softer than COLOR_TEXT, brighter than COLOR_DIM)
COLOR_DIM=0xff4e4e4e      # off, inactive, separators
COLOR_WORKING=0xff4da6ff  # AI agent actively working (blue)
COLOR_TASK=0xff2dd4bf     # AI agent waiting on background shell/subagent (cyan/teal)
COLOR_ACTIVE=0xffff9500   # running, highlighted (orange; also AI 5%<left<=10%)
COLOR_CRIT=0xffd45500     # AI low-quota critical (dark-orange, 0%<left<=5%)
COLOR_WARN=0xfffdbc40     # warning / waiting on input (Apple yellow)
COLOR_ALERT=0xfffc5753    # alert / usage limit reached (Apple red)
COLOR_WHITE=0xffffffff    # emphasis
COLOR_BAR=0xff000000      # bar background

# ── general helpers ──────────────────────────────────────────────────────────

# t <seconds> <command…> — run a command, kill it if it takes longer.
t() { perl -e 'alarm shift; exec @ARGV' "$@"; }

# poll <tries> <interval> <command…> — retry a command until it succeeds.
poll() {
    local tries=$1 interval=$2 i
    shift 2
    for ((i = 0; i < tries; i++)); do
        "$@" && return 0
        sleep "$interval"
    done
    return 1
}

# wait_for <seconds> <command…> — check every 0.2 s until the command succeeds,
# <seconds> wall-clock seconds have elapsed, or seconds×5 tries are used up.
# Checking $SECONDS stops a slow/timed-out command (e.g. a 3 s SwitchAudioSource
# call against a hung coreaudiod) from turning wait_for 15 into 4 minutes.
wait_for() {
    local max=$(( $1 * 5 )) deadline=$(( SECONDS + $1 )) i
    shift
    for ((i = 0; i < max; i++)); do
        "$@" && return 0
        (( SECONDS >= deadline )) && return 1
        sleep 0.2
    done
    return 1
}

# app_running <process name> — exact process-name match.
app_running() { pgrep -xq "$1"; }

# still_focused_app <app> — exit 0 if <app> is still the frontmost focused
# window (matching both yabai and macOS's real frontmost app via lsappinfo)
# and no mouse button is currently held down.
still_focused_app() {
    local want="${1:-}" want_norm yabai_app asn front_name
    [[ -n "$want" ]] || return 1

    # Never resize, centre, or send keys while the user is clicking or dragging.
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard ok --buttons-only || return 1
    fi

    want_norm=$(tr '[:upper:]' '[:lower:]' <<<"${want#$'\xe2\x80\x8e'}")

    # Check yabai's focused window first.
    yabai_app=$(yabai -m query --windows --window 2>/dev/null | jq -r '.app // empty')

    # Cross-check macOS's real frontmost app (catches apps yabai can't track
    # focus for, such as has-ax-reference: false windows or Logi Tune).
    asn=$(lsappinfo front 2>/dev/null)
    if [[ -n "$asn" ]]; then
        front_name=$(lsappinfo info -only name "$asn" 2>/dev/null | sed -n 's/.*"LSDisplayName"="\([^"]*\)".*/\1/p')
        if [[ -n "$front_name" && "$(tr '[:upper:]' '[:lower:]' <<<"${front_name#$'\xe2\x80\x8e'}")" != "$want_norm" ]]; then
            return 1
        fi
    fi

    if [[ -n "$yabai_app" && "$(tr '[:upper:]' '[:lower:]' <<<"${yabai_app#$'\xe2\x80\x8e'}")" == "$want_norm" ]]; then
        return 0
    fi

    # If macOS itself confirms <want> is frontmost and yabai lists a real
    # non-sticky has-ax-reference: false window of <want> on the current space
    # (desk trace 2027-01-01: Firefox window 212), yabai's focused window is
    # stale — treat <want> as focused so ctrl - f doesn't run a redundant pass.
    if [[ -n "${front_name:-}" ]] \
        && yabai -m query --windows --space 2>/dev/null \
            | jq -e --arg w "$want_norm" 'any(.[];
                ((.app // "" | gsub("\u200e"; "") | ascii_downcase) == $w)
                and ."has-ax-reference" == false
                and (."is-sticky" | not)
                and (."is-minimized" | not)
                and (.frame.w // 0) > 0 and (.frame.h // 0) > 0)' >/dev/null 2>&1; then
        return 0
    fi

    return 1
}

# ── displays, spaces, cursor ─────────────────────────────────────────────────

# builtin_display_index — print yabai's index for the built-in display
# (empty in clamshell mode).
builtin_display_index() {
    yabai -m query --displays 2>/dev/null \
        | jq -r --arg u "$BUILTIN_DISPLAY_UUID" '.[] | select(.uuid == $u) | .index' \
        | head -n 1
}

# display_center [selector] — print "x,y", the usable centre of a display
# (on the built-in screen shifted down by BUILTIN_DISPLAY_Y_OFFSET).
# Selector is anything yabai accepts (index, next, prev, mouse, …);
# without one it is the focused display.
display_center() {
    yabai -m query --displays --display ${1:+"$1"} 2>/dev/null \
        | jq -r --arg builtin "$BUILTIN_DISPLAY_UUID" --argjson offset "$BUILTIN_DISPLAY_Y_OFFSET" '
            (if .uuid == $builtin then $offset else 0 end) as $dy
            | .frame | "\((.x + .w / 2) | floor),\((.y + .h / 2 + $dy) | floor)"'
}

# cliclick_at <action> <x,y> — run a cliclick action (m = move, c = click)
# at absolute coordinates. The "=" keeps negative coordinates (a display left
# of or above the main one) from being read as a relative move.
cliclick_at() { cliclick "$1:=${2%,*},=${2#*,}"; }

# ── input guard (suppress automatic centring/focus on user mouse or key input) ─
# Distance threshold in screen points from the anchor taken when a hotkey or
# script started: small bumps / trackball desk vibration (1–5 px) are ignored;
# intentional moves (30–300+ px), held buttons, or any new hardware keyDown
# (e.g. cmd+tab / alt+tab) suppress automatic centring and delayed focus pulls.
MOUSE_MOVE_THRESHOLD=20

# mouse_pos — current cursor position "x,y" (~3 ms via mouse_guard, fallback cliclick).
mouse_pos() {
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard pos
    else
        cliclick p: | tr -d '[:space:]'
    fi
}

# key_count — current HID keyDown counter (~3 ms via mouse_guard; empty if unavailable).
key_count() {
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard keys
    fi
}

# key_anchor [count] — snapshot and export KEY_ANCHOR (default: current HID
# keyDown counter). Call right after a script sends a synthetic key itself
# (skhd -k) so its own keypress never suppresses the follow-up centring.
key_anchor() {
    KEY_ANCHOR="${1:-$(key_count)}"
    export KEY_ANCHOR
}

# mouse_anchor [x,y] — snapshot and export MOUSE_ANCHOR (cursor position) and
# KEY_ANCHOR (HID keyDown count) in one mouse_guard call. Call at the start of
# a script that auto-centres later, and again right after any intentional cursor
# warp it performs itself. When an explicit x,y is passed, preserves an existing
# KEY_ANCHOR so earlier keyboard input still suppresses.
mouse_anchor() {
    if [[ -n "${1:-}" ]]; then
        MOUSE_ANCHOR="$1"
        [[ -n "${KEY_ANCHOR:-}" ]] || KEY_ANCHOR=$(key_count)
    elif command -v mouse_guard >/dev/null 2>&1; then
        local state
        state=$(mouse_guard state)
        if [[ "$state" == *" "* ]]; then
            MOUSE_ANCHOR="${state%% *}"
            KEY_ANCHOR="${state#* }"
        else
            MOUSE_ANCHOR="$state"
        fi
    else
        MOUSE_ANCHOR=$(cliclick p: | tr -d '[:space:]')
    fi
    export MOUSE_ANCHOR KEY_ANCHOR
}

# anchor_env_prefix — validated "MOUSE_ANCHOR=... KEY_ANCHOR=... " string for
# embedding into one-shot yabai signal actions.
anchor_env_prefix() {
    local p=""
    [[ "${MOUSE_ANCHOR:-}" =~ ^-?[0-9]+,-?[0-9]+$ ]] && p+="MOUSE_ANCHOR=$MOUSE_ANCHOR "
    [[ "${KEY_ANCHOR:-}" =~ ^[0-9]+$ ]] && p+="KEY_ANCHOR=$KEY_ANCHOR "
    printf '%s' "$p"
}

# mouse_idle — true (0) if the user has NOT moved the mouse ≥ MOUSE_MOVE_THRESHOLD
# since MOUSE_ANCHOR, has NOT pressed a new key since KEY_ANCHOR, and is not
# holding a mouse button (when anchors are unset, falls back to HID timers).
mouse_idle() {
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard ok ${MOUSE_ANCHOR:+--anchor "$MOUSE_ANCHOR"} \
            ${KEY_ANCHOR:+--key-anchor "$KEY_ANCHOR"} \
            --threshold "$MOUSE_MOVE_THRESHOLD"
        return $?
    fi
    # Fallback without Command Line Tools / mouse_guard: check anchor distance via cliclick.
    [[ -n "${MOUSE_ANCHOR:-}" && "$MOUSE_ANCHOR" == *,* ]] || return 0
    local cur cx cy ax ay dx dy
    cur=$(cliclick p: | tr -d '[:space:]')
    [[ "$cur" == *,* ]] || return 0
    cx=${cur%%,*} cy=${cur#*,} ax=${MOUSE_ANCHOR%%,*} ay=${MOUSE_ANCHOR#*,}
    dx=$((cx - ax)) dy=$((cy - ay))
    (( dx * dx + dy * dy < MOUSE_MOVE_THRESHOLD * MOUSE_MOVE_THRESHOLD ))
}

# mouse_move_if_idle <x,y> — atomically check mouse_idle (pointer, buttons,
# keyboard) and move the cursor to x,y (~3 ms via mouse_guard, fallback
# cliclick). Returns 0 if moved, 1 if suppressed. Updates MOUSE_ANCHOR on move.
mouse_move_if_idle() {
    local pos=$1
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard move --if-ok ${MOUSE_ANCHOR:+--anchor "$MOUSE_ANCHOR"} \
            ${KEY_ANCHOR:+--key-anchor "$KEY_ANCHOR"} \
            --threshold "$MOUSE_MOVE_THRESHOLD" "$pos" || return 1
    else
        mouse_idle || return 1
        cliclick_at m "$pos"
    fi
    MOUSE_ANCHOR=$pos
    export MOUSE_ANCHOR
}

# mouse_move_force <x,y> — unconditional cursor move (~3 ms via mouse_guard,
# fallback cliclick). Updates MOUSE_ANCHOR.
mouse_move_force() {
    local pos=$1
    if command -v mouse_guard >/dev/null 2>&1; then
        mouse_guard move "$pos"
    else
        cliclick_at m "$pos"
    fi
    MOUSE_ANCHOR=$pos
    export MOUSE_ANCHOR
}

# window_on_display <window id> <display index> — yabai reports the window's
# centre inside that display. Its frame lags behind a move to another display
# (seconds at times), and cliclick_focus would send the mouse to the old place,
# where focus follows it to another window: poll this before cliclick_focus.
window_on_display() {
    local d w
    d=$(yabai -m query --displays --display "$2" 2>/dev/null) || return 1
    w=$(yabai -m query --windows --window "$1" 2>/dev/null) || return 1
    jq -e -n --argjson d "$d" --argjson w "$w" '
        ($w.frame.x + $w.frame.w / 2) as $x | ($w.frame.y + $w.frame.h / 2) as $y
        | $x >= $d.frame.x and $x < $d.frame.x + $d.frame.w
          and $y >= $d.frame.y and $y < $d.frame.y + $d.frame.h' >/dev/null
}

# maximise_on_display <window id> <display index> — maximise a window that was
# just sent to that display, and repeat (up to 3 times) until yabai reports it
# there. Sometimes the first maximise doesn't take: the window keeps its old
# size (bigger than the laptop screen, over the notch) and yabai its old frame.
maximise_on_display() {
    local _
    for _ in 1 2 3; do
        yabai -m window "$1" --grid 1:1:0:0:1:1 2>/dev/null
        poll 10 0.05 window_on_display "$1" "$2" && return 0
    done
    return 1
}

# fixed_size <app> <title> — print "w h" for windows that always keep one size,
# centred on their display; nothing for all others (they get maximised).
#   TotalMix FX main window: 1178×770, its size on 2026-12-10 (the settings
#   and other small windows are left alone).
#   DeepL (Safari web app): 1737×1073, centred on whichever display the mouse
#   is on (also kept at that size when moved between displays).
fixed_size() {
    case "$1|$2" in
        "TotalMix FX|RME TotalMix FX"*) echo "1178 770" ;;
        "DeepL|"*)                      echo "1737 1073" ;;
    esac
}

# display_rule <app> — the display an app's windows belong on: "first" (at
# the desk the external display, on the go the built-in one), "last", or
# "builtin" (resolved via $BUILTIN_DISPLAY_UUID, falling back to last in
# clamshell); nothing for all other apps. place_on_mouse_display looks it up
# each time a window opens. It replaces yabai's `rule --add … display=first|last`:
# yabai turns "first" into one fixed display when the rule is added (= when
# yabai starts), so after switching between laptop and desk the rule pointed at
# the wrong display, and its move put windows mostly off-screen (desk trace
# 2026-12-11: a Thunderbird reply window at -1760,580).
# History: TextEdit used to be pinned to `first` (added 2025-05-06 in a1b9586
# as a yabai rule, moved here on 2026-12-11 in e71bffd). Dropped on 2026-12-26
# so TextEdit follows the mouse like other apps; restore `TextEdit) echo first ;;`
# if a fixed display is ever needed again.
display_rule() {
    case "$1" in
        "SoundID Reference")  echo builtin ;;
        "TotalMix FX")        echo builtin ;;
        Notes)                echo builtin ;;
        foobar2000)           echo builtin ;;
    esac
}

# always_maximise <app> <title> — windows that open maximised on the display
# the mouse is on, every time: Thunderbird's compose windows (reply, new
# message). Thunderbird itself opens them where and at the size the last one
# was closed — often on the other display (and the rest of Thunderbird
# follows the mouse like every other app: no display_rule).
always_maximise() {
    case "$1|$2" in
        "Thunderbird|Write: "*) return 0 ;;
    esac
    return 1
}

# window_fully_on_any_display <window id> — the whole window lies on one of
# the displays (1 px tolerance).
window_fully_on_any_display() {
    local ds w
    ds=$(yabai -m query --displays 2>/dev/null) || return 1
    w=$(yabai -m query --windows --window "$1" 2>/dev/null) || return 1
    jq -e -n --argjson ds "$ds" --argjson w "$w" '
        $w.frame as $f | any($ds[]; .frame as $s
            | $f.x >= $s.x - 1 and $f.y >= $s.y - 1
              and $f.x + $f.w <= $s.x + $s.w + 1 and $f.y + $f.h <= $s.y + $s.h + 1)' >/dev/null
}

# window_fully_on_display <window id> <display index> — the whole window lies
# on that display (1 px tolerance).
window_fully_on_display() {
    local d w
    d=$(yabai -m query --displays --display "$2" 2>/dev/null) || return 1
    w=$(yabai -m query --windows --window "$1" 2>/dev/null) || return 1
    jq -e -n --argjson d "$d" --argjson w "$w" '
        $w.frame as $f | $d.frame as $s
        | $f.x >= $s.x - 1 and $f.y >= $s.y - 1
          and $f.x + $f.w <= $s.x + $s.w + 1 and $f.y + $f.h <= $s.y + $s.h + 1' >/dev/null
}

# window_at_frame <window id> <x> <y> <w> <h> — yabai reports the window's
# frame within 4 px of that position and size (macOS rounds Retina frames by
# 1–2 px). Keeps center_on_display from stopping early when the window was
# already on that display (where window_on_display is true immediately) and
# its first --resize was clamped by the screen edge before --move ran.
window_at_frame() {
    yabai -m query --windows --window "$1" 2>/dev/null \
        | jq -e --argjson x "$2" --argjson y "$3" --argjson w "$4" --argjson h "$5" '
            .frame | (.x - $x) >= -4 and (.x - $x) <= 4
                 and (.y - $y) >= -4 and (.y - $y) <= 4
                 and (.w - $w) >= -4 and (.w - $w) <= 4
                 and (.h - $h) >= -4 and (.h - $h) <= 4' >/dev/null
}

# center_on_display <window id> <display index> <w> <h> — give the window that
# size (clamped to the display's usable bounds) and put it in the middle of the
# display, where macOS's own "Centre" (ctrl + alt - down) puts it: on the
# external display the whole frame, on the built-in one the part below the
# notch strip (shifted down by BUILTIN_DISPLAY_Y_OFFSET, like display_center).
# Repeated (up to 3 times) until yabai reports the window on that display and
# at that frame (within 4 px).
center_on_display() {
    local x y tw th i
    read -r x y tw th < <(yabai -m query --displays --display "$2" 2>/dev/null \
        | jq -r --argjson w "$3" --argjson h "$4" \
            --arg builtin "$BUILTIN_DISPLAY_UUID" --argjson offset "$BUILTIN_DISPLAY_Y_OFFSET" '
            (if .uuid == $builtin then $offset else 0 end) as $dy
            | .frame
            | (if $w < .w then $w else .w end) as $tw
            | (if $h < (.h - 2 * $dy) then $h else (.h - 2 * $dy) end) as $th
            | "\((.x + (.w - $tw) / 2) | floor) \((.y + (.h - $th) / 2 + $dy) | floor) \($tw | floor) \($th | floor)"')
    [[ -n "$x" && -n "$y" && -n "$tw" && -n "$th" ]] || return 1
    for i in 1 2 3; do
        yabai -m window "$1" --resize "abs:$tw:$th" 2>/dev/null
        yabai -m window "$1" --move "abs:$x:$y" 2>/dev/null
        if poll 10 0.05 window_on_display "$1" "$2"; then
            window_at_frame "$1" "$x" "$y" "$tw" "$th" && return 0
            (( i < 3 )) && sleep 0.05
        fi
    done
    window_on_display "$1" "$2"
}

# place_on_display <window id> <display index> — after a window was sent to
# that display: fixed-size windows (fixed_size) centred at their size, all
# others maximised (maximise_on_display).
place_on_display() {
    local app title w h
    IFS=$'\t' read -r app title < <(yabai -m query --windows --window "$1" 2>/dev/null \
        | jq -r '[.app, .title] | @tsv')
    read -r w h < <(fixed_size "$app" "$title")
    if [[ -n "$w" ]]; then
        center_on_display "$1" "$2" "$w" "$h"
    else
        maximise_on_display "$1" "$2"
    fi
}

# center_cursor_on_display [selector] — move the mouse to a display's centre.
center_cursor_on_display() {
    local pos
    pos=$(display_center "${1:-}")
    [[ -n "$pos" ]] && mouse_move_force "$pos"
}

# visible_space_is_empty <display> — no visible windows on the display.
# Counts windows, not the space's window list: that list also holds windows
# you can't see (Shottr's invisible window on every space, tooltips), so a
# space that looks empty never counted as empty.
visible_space_is_empty() {
    [[ $(yabai -m query --windows \
        | jq --argjson d "$1" '[.[] | select(.display == $d and ."is-visible" == true)] | length') == 0 ]]
}

# click_without_modifiers — left click at the mouse position whose events
# carry no modifiers: their own event source (its own modifier state, not the
# keyboard's) and flags cleared, even while keys are still held. A plain
# synthetic click (cliclick) carries the keys still held from the hotkey:
# alt + cmd + click on the desktop hides all other apps, ctrl + click opens
# the context menu. Desk-tested 2026-12-11 with alt + cmd held: nothing
# hidden. (A fake key-up event wouldn't hold: the keyboard still reports the
# keys as down.)
click_without_modifiers() {
    osascript -l JavaScript -e 'ObjC.import("CoreGraphics");
        var src = $.CGEventSourceCreate($.kCGEventSourceStatePrivate);
        var loc = $.CGEventGetLocation($.CGEventCreate(null));
        function post(type) {
            var e = $.CGEventCreateMouseEvent(src, type, loc, $.kCGMouseButtonLeft);
            $.CGEventSetFlags(e, 0);
            $.CGEventPost($.kCGHIDEventTap, e);
        }
        post($.kCGEventLeftMouseDown); delay(0.02); post($.kCGEventLeftMouseUp)' > /dev/null 2>&1
}

# reveal_desktop — click the desktop and unhide hidden apps, so an empty
# space really shows the desktop instead of keeping a hidden app focused.
# The click carries no modifiers, so the hotkey's keys may still be held.
# Hidden apps come from AppKit (~70 ms), any kind of app. System Events'
# "every process whose visible is false" took 1.5–1.8 s: it also walks the
# ~140 background and menu-bar processes, which it all calls invisible
# (review 2026-12-11).
reveal_desktop() {
    click_without_modifiers
    osascript -l JavaScript -e 'ObjC.import("AppKit")
        var apps = $.NSWorkspace.sharedWorkspace.runningApplications
        for (var i = 0; i < apps.count; i++) {
            var app = apps.objectAtIndex(i)
            if (app.hidden) app.unhide
        }' > /dev/null
}

# restart_karabiner_agent — restart Karabiner's user agent. Its launchd name
# changes between Karabiner versions (…karabiner_console_user_server, now
# …Karabiner-Console-User-Server-v3), so it is looked up instead of hardcoded.
restart_karabiner_agent() {
    local label
    label=$(launchctl list | awk 'tolower($3) ~ /karabiner.console.user.server/ { print $3; exit }')
    [[ -n "$label" ]] && launchctl kickstart -k "gui/$(id -u)/$label"
}

# has_native_fullscreen — true if any space is a macOS native-fullscreen space.
has_native_fullscreen() {
    [[ $(yabai -m query --spaces | jq '[.[] | select(."is-native-fullscreen")] | length') -gt 0 ]]
}

# destroy_empty_spaces — remove every space without real windows. Sticky
# windows, Shottr and tooltips (AXHelpTag) don't count as real.
destroy_empty_spaces() {
    local spaces ignored
    spaces=$(yabai -m query --spaces)
    ignored=$(yabai -m query --windows \
        | jq '[.[] | select(."is-sticky" or .app == "Shottr" or .role == "AXHelpTag") | .id]')
    jq -r --argjson ign "$ignored" '.[] | select((.windows - $ign) == []) | .index' <<< "$spaces" \
        | sort -nr \
        | xargs -I {} yabai -m space {} --destroy
}

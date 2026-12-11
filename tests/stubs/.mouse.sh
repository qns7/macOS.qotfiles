# shellcheck shell=bash
# tests/stubs/.mouse.sh — the fake mouse, shared by the cliclick, mouse_display
# and yabai stubs. It starts at MOUSE_POS (default 1280,720, display 1's
# centre) and follows every cliclick move or click, kept in $LOG.mouse
# (tests/run.sh starts each run without one).
MOUSE_FILE="$LOG.mouse"

# user_moves — MOUSE_USER_MOVE='N:x,y': the user moves the mouse to x,y just
# before the script reads its position for the Nth time (cliclick p).
user_moves() {
    [[ -n "${MOUSE_USER_MOVE:-}" ]] || return 0
    local n
    n=$(( $(cat "$LOG.reads" 2>/dev/null || echo 0) + 1 ))
    echo "$n" > "$LOG.reads"
    [[ $n == "${MOUSE_USER_MOVE%%:*}" ]] && echo "${MOUSE_USER_MOVE#*:}" > "$MOUSE_FILE"
    return 0
}

mouse_pos() { if [[ -s "$MOUSE_FILE" ]]; then cat "$MOUSE_FILE"; else echo "${MOUSE_POS:-1280,720}"; fi; }

# mouse_move <cliclick command> — m:=x,=y / c:x,y / m:+0,-1 / c:. …
mouse_move() {
    local cmd=$1 coords x y cx cy
    [[ $cmd =~ ^(m|c|dc|rc|tc|dd|du|dm):(.+)$ ]] || return 0
    coords=${BASH_REMATCH[2]}
    [[ $coords == . || $coords != *,* ]] && return 0      # at the current position
    IFS=, read -r cx cy <<< "$(mouse_pos)"
    x=${coords%%,*} y=${coords#*,}
    case $x in =*) x=${x#=} ;; [+-]*) x=$((cx + x)) ;; esac
    case $y in =*) y=${y#=} ;; [+-]*) y=$((cy + y)) ;; esac
    echo "$x,$y" > "$MOUSE_FILE"
}

# mouse_display — index of the display under the fake mouse. Before any move
# MOUSE_DISPLAY (if set) wins: it says where the mouse starts.
mouse_display() {
    if [[ ! -s "$MOUSE_FILE" && -n "${MOUSE_DISPLAY:-}" ]]; then echo "$MOUSE_DISPLAY"; return; fi
    local x y i
    IFS=, read -r x y <<< "$(mouse_pos)"
    i=$(jq -r --argjson x "$x" --argjson y "$y" 'first(.[] | select(.frame.x <= $x and $x < .frame.x + .frame.w
        and .frame.y <= $y and $y < .frame.y + .frame.h) | .index) // empty' "$FIX/displays.json")
    echo "${i:-${MOUSE_DISPLAY:-1}}"
}

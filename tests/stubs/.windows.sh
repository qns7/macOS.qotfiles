# shellcheck shell=bash
# tests/stubs/.windows.sh — the fake window list, shared by the yabai and
# cliclick_focus stubs. Normally the fixture's windows.json. To let a window
# go away during a run: once the log contains YABAI_AFTER (e.g. 'cmd - q'),
# the windows in YABAI_GONE (ids, space-separated) are gone, and YABAI_FOCUS
# (an id) has the focus — or nothing, if it's empty.
fake_windows() {
    if [[ -n "${YABAI_AFTER:-}" ]] && grep -qF -- "$YABAI_AFTER" "$LOG" 2>/dev/null; then
        jq --arg gone "${YABAI_GONE:-}" --arg focus "${YABAI_FOCUS:-}" '
            ($gone | split(" ")) as $g
            | [.[] | select((.id | tostring) as $i | $g | index($i) | not)
                   | ."has-focus" = ((.id | tostring) == $focus)]' "$FIX/windows.json"
    else
        cat "$FIX/windows.json"
    fi
}

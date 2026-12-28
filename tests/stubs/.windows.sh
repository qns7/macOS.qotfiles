# shellcheck shell=bash
# tests/stubs/.windows.sh — the fake window list, shared by the yabai and
# cliclick_focus stubs. Normally the fixture's windows.json. To let a window
# go away or change z-order during a run: once the log contains YABAI_AFTER
# (e.g. 'cmd - q' or 'space --focus 2'), the windows in YABAI_GONE (ids,
# space-separated) are gone, YABAI_FOCUS (an id) has the focus — or nothing,
# if it's empty — and YABAI_TOP (an id) moves to the front of the list (and
# becomes visible, simulating macOS restoring z-order once a space is on screen).
fake_windows() {
    if [[ -n "${YABAI_AFTER:-}" ]] && grep -qF -- "$YABAI_AFTER" "$LOG" 2>/dev/null; then
        jq --arg gone "${YABAI_GONE:-}" --arg focus "${YABAI_FOCUS:-}" --arg top "${YABAI_TOP:-}" '
            ($gone | split(" ")) as $g
            | [.[] | select((.id | tostring) as $i | $g | index($i) | not)
                   | ."has-focus" = ((.id | tostring) == $focus)
                   | if $top != "" and ((.id | tostring) == $top or (.id | tostring) == $focus) then ."is-visible" = true else . end]
            | if $top != "" then
                  map(select((.id | tostring) == $top)) + map(select((.id | tostring) != $top))
              else . end' "$FIX/windows.json"
    else
        cat "$FIX/windows.json"
    fi
}

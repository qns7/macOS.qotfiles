#!/bin/bash
# shellcheck disable=SC2016  # "$HOME" in the sed / grep patterns is literal text on purpose
# ─────────────────────────────────────────────────────────────────────────────
# tests/run.sh — check that a change does what you meant, and nothing else.
#
#   tests/run.sh <script> <scenario> [VAR=value …]   one script, old vs. new
#   tests/run.sh --suite                              every check in suite.txt
#   tests/run.sh --skhd                               all skhd bindings, old vs. new
#   tests/run.sh --shell                              aliases / functions / PATH, old vs. new
#   tests/run.sh --compare <old file> <new file> <scenario> [VAR=value …]
#                                                     any two scripts (e.g. an old skhd
#                                                     command line saved to a file vs. a new script)
#
# "old" = the last commit (or REF=<commit>), "new" = the files as they are now.
#
# Scripts run against FAKE commands (stubs/): yabai answers from fixtures/,
# cliclick, sketchybar, osascript, skhd, … only write down what they would do.
# Nothing moves on screen, nothing is launched. The two logs are compared;
# read-only queries are ignored when only their number differs.
#
# Script options:  ARGS="…" (arguments, split like the shell: ARGS='"two words"'), OLD=<path> / OLDARGS="…" (compare
#                  against a different old file, e.g. after a rename or merge)
# Expectations:    EXPECT='regex' (a line of the new run must match) and NOT='regex'
#                  (no line may match), both repeatable, grep -E on the new log —
#                  they hold whatever old vs. new says, so a fixed bug stays fixed
#                  after its commit. A miss prints FAIL and the new log.
# Fake mouse:      starts at MOUSE_POS, follows cliclick moves and cliclick_focus;
#                  each log ends with "mouse at x,y" (stubs/.mouse.sh)
# Fake state:      FRONT_APP, PGREP_RUNNING, PS_ETIME, MOUSE_POS, MOUSE_DISPLAY, AUDIO_OUT,
#                  AUDIO_DEVICES, VOLUME, YABAI_FAIL, KEYLIGHT_JSON, … (see stubs/)
# Scenarios:       a folder of fixtures/ (yabai's displays, spaces, windows);
#                  tests/README.md says what each one holds
# ─────────────────────────────────────────────────────────────────────────────

TESTS="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$TESTS")"
REF="${REF:-HEAD}"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-tests.XXXX")"
# Scripts keep their state in /tmp (click_date's PID file, mouse_dock's saved
# position, …). prep points them at $WORK/tmp instead, so a test run can't
# kill or reset the real ones.
mkdir -p "$WORK/tmp"

# ── one script ──────────────────────────────────────────────────────────────

# prep <out> — copy a script so every command resolves to a stub. Refuses to
# run anything that could still reach a real program by its full path.
prep() {
    sed -E \
        -e 's#/opt/homebrew/bin/##g; s#/usr/local/bin/##g; s#/usr/bin/(osascript|open)#\1#g; s#/bin/launchctl#launchctl#g' \
        -e 's#(~|\$HOME|/Users/q)/bin/##g; s#(~|\$HOME|/Users/q)/\.local/bin/##g' \
        -e 's#(~|\$HOME|/Users/q)/\.config/sketchybar/plugins/##g' \
        -e 's#(~|\$HOME|/Users/q)/Developer/APPS/capslock_off/##g' \
        -e 's#^export PATH=.*#: PATH line removed for the test#' \
        -e 's#/System/Library/PrivateFrameworks/SystemAdministration\.framework/Resources/##g' \
        -e "s#'/Library/Application Support/org\.pqrs/Karabiner-Elements/bin/karabiner_cli'#karabiner_cli#g" \
        -e 's#/Applications/Karabiner-Elements\.app/Contents/Helpers/karabiner_cli#karabiner_cli#g' \
        -e "s#/tmp/#$WORK/tmp/#g" \
        > "$1"
    # (the rewritten /tmp paths point into $WORK, which may be under /Users)
    if grep -vE '^\s*#' "$1" | grep -vE 'common\.sh|df -H' | sed "s#$WORK/tmp/##g" \
        | grep -nE '(/opt/|/usr/local/|/Users/|/Library/|/System/|/Applications/|~/|\$HOME/)'; then
        echo "GATE  $1: a full path to a real program is left — not running it"
        return 2
    fi
}

check_script() {
    local file=$1 scen=$2; shift 2
    local args="" old="$file" oldargs="" kv v a rc name re result=0 start_pos=1280,720
    local -a expects=() nots=() envs=()
    for kv in "$@"; do
        case $kv in
            ARGS=*)    args=${kv#ARGS=} ;;
            OLD=*)     old=${kv#OLD=} ;;
            OLDARGS=*) oldargs=${kv#OLDARGS=} ;;
            EXPECT=*)  expects+=("${kv#EXPECT=}"); continue ;;
            NOT=*)     nots+=("${kv#NOT=}"); continue ;;
            MOUSE_POS=*) start_pos=${kv#MOUSE_POS=} ;;
        esac
        envs+=("$kv")
    done
    name=$(echo "$file" | tr / _)
    mkdir -p "$WORK/old" "$WORK/new"
    if [[ -n "${COMPARE_OLD:-}" ]]; then        # --compare: two explicit files
        prep "$WORK/old/$name" < "$COMPARE_OLD" || return 2
        prep "$WORK/new/$name" < "$COMPARE_NEW" || return 2
    else
        git -C "$REPO" show "$REF:$old" 2>/dev/null | prep "$WORK/old/$name" || return 2
        prep "$WORK/new/$name" < "$REPO/$file" || return 2
    fi
    # lib/common.sh: old loads the one from $REF, new the one in this checkout
    # (not ~/.config's live copy, which would hide changes to it). Copied as is,
    # like the live file before: it only appends to PATH, so stubs still win.
    if [[ -n "${COMPARE_OLD:-}" ]]; then cp "$REPO/lib/common.sh" "$WORK/old/common.sh"
    else git -C "$REPO" show "$REF:lib/common.sh" > "$WORK/old/common.sh" 2>/dev/null || return 2; fi
    cp "$REPO/lib/common.sh" "$WORK/new/common.sh"
    for v in old new; do
        sed -i '' "s#\"\$HOME/\.config/lib/common\.sh\"#\"$WORK/$v/common.sh\"#" "$WORK/$v/$name"
    done

    for v in old new; do
        : > "$WORK/$v.log"; rm -f "$WORK/$v.log.mouse" "$WORK/$v.log.reads" "$WORK/$v.log.keys" "$WORK/$v.log.kreads"   # fake mouse/keys reset
        rm -rf "$WORK/tmp" && mkdir -p "$WORK/tmp"   # each version starts with an empty /tmp
        if [[ ! -s "$WORK/$v/$name" ]]; then echo "(no $v version)" > "$WORK/$v.log"; continue; fi
        if [[ $v == old && "$old" != "$file" ]]; then a=$oldargs; else a=$args; fi
        # split like the shell does, so ARGS='"Visual Studio Code"' stays one argument
        argv=()
        [[ -n "$a" ]] && eval "argv=($a)"
        # Reset SIGPIPE to DEFAULT before exec: GitHub Actions' Node.js runner
        # starts steps with SIGPIPE ignored, which POSIX bash cannot undo —
        # causing writers into `grep -q` (e.g. stubs/pmset in batt.sh) to emit
        # racy "write error: Broken pipe" stderr lines and false DIFFs on CI.
        env -i HOME="$HOME" PATH="$TESTS/stubs:/usr/bin:/bin:/usr/sbin:/sbin" \
            CHATGPT_PROFILES_DIR="$WORK/tmp/codex-profiles" \
            CHATGPT_SECONDARY_CODEX_HOME="$WORK/tmp/codex-secondary" \
            CHATGPT_SECONDARY_USER_DATA="$WORK/tmp/codex-profiles/secondary/user-data" \
            CHATGPT_TERTIARY_CODEX_HOME="$WORK/tmp/codex-tertiary" \
            CHATGPT_TERTIARY_USER_DATA="$WORK/tmp/codex-profiles/tertiary/user-data" \
            LOG="$WORK/$v.log" FIX="$TESTS/fixtures/$scen" ${envs[@]+"${envs[@]}"} \
            perl -e '$SIG{PIPE} = "DEFAULT"; alarm 20; exec @ARGV' bash "$WORK/$v/$name" ${argv[@]+"${argv[@]}"} >> "$WORK/$v.log" 2>&1
        rc=$?
        # wait for background jobs the script started (they keep writing to the log)
        for _ in $(seq 1 300); do pgrep -f "$WORK/$v/$name" > /dev/null || break; sleep 0.1; done
        echo "exit $rc" >> "$WORK/$v.log"
        echo "mouse at $(cat "$WORK/$v.log.mouse" 2>/dev/null || echo "$start_pos (not moved)")" >> "$WORK/$v.log"
    done

    actions() { grep -vE '^(yabai -m query|pgrep |ps |sketchybar --query|cliclick p|SwitchAudioSource -c|mouse_display|mouse_guard (pos|keys|state|ok))' "$1"; }
    if diff -q "$WORK/old.log" "$WORK/new.log" > /dev/null; then
        echo "SAME  $file [$scen] ($(wc -l < "$WORK/new.log" | tr -d ' ') steps)"
    elif diff -q <(actions "$WORK/old.log") <(actions "$WORK/new.log") > /dev/null; then
        echo "SAME  $file [$scen] (same actions; only read-only queries differ)"
    else
        echo "DIFF  $file [$scen]"
        diff "$WORK/old.log" "$WORK/new.log" | sed 's/^/      /'
        result=1
    fi

    # expectations: checked on the new run alone
    local missed=()
    for re in ${expects[@]+"${expects[@]}"}; do
        ((EXP_TOTAL++)); grep -qE -- "$re" "$WORK/new.log" || missed+=("expected, not found: /$re/")
    done
    for re in ${nots[@]+"${nots[@]}"}; do
        ((EXP_TOTAL++)); grep -qE -- "$re" "$WORK/new.log" && missed+=("found, must not be there: /$re/")
    done
    if (( ${#missed[@]} )); then
        ((EXP_FAILED += ${#missed[@]}))
        echo "FAIL  $file [$scen]"
        printf '      %s\n' "${missed[@]}"
        echo "      new log:"; sed 's/^/        /' "$WORK/new.log"
        result=$((result | 4))
    fi
    return $result
}
EXP_TOTAL=0 EXP_FAILED=0

# ── whole areas ─────────────────────────────────────────────────────────────

run_suite() {
    local line file failed=0 total=0 rc
    while IFS= read -r line; do
        [[ -z "$line" || "$line" == \#* ]] && continue
        # split like the shell (quotes keep ARGS='"two words"' together), no globbing yet
        parts=(); set -f; eval "parts=($line)"; set +f
        for file in "$REPO"/${parts[0]}; do          # the script field may be a glob
            ((total++))
            check_script "${file#"$REPO"/}" "${parts[@]:1}"; rc=$?
            (( rc & 1 || rc == 2 )) && ((failed++))
        done
    done < "$TESTS/suite.txt"
    echo "── $((total - failed)) of $total checks unchanged, $failed changed · $((EXP_TOTAL - EXP_FAILED)) of $EXP_TOTAL expectations met"
    (( failed == 0 && EXP_FAILED == 0 ))
}

check_skhd() {
    mkdir -p "$WORK/skhd_old"
    git -C "$REPO" archive "$REF" skhd | tar -x -C "$WORK/skhd_old"
    python3 "$TESTS/skhd_bindings.py" "$WORK/skhd_old/skhd" | sort > "$WORK/skhd_old.txt"
    python3 "$TESTS/skhd_bindings.py" "$REPO/skhd" | sort > "$WORK/skhd_new.txt"
    if diff -q "$WORK/skhd_old.txt" "$WORK/skhd_new.txt" > /dev/null; then
        echo "SAME  skhd: all $(wc -l < "$WORK/skhd_new.txt" | tr -d ' ') bindings unchanged"
    else
        echo "DIFF  skhd bindings (< old, > new):"
        diff "$WORK/skhd_old.txt" "$WORK/skhd_new.txt" | grep '^[<>]' | sed 's/^/      /'
        return 1
    fi
}

check_shell() {
    # zsh reads .zprofile / .zshrc from $ZDOTDIR: one folder with the old files,
    # one with the new ones; compare everything the shell ends up defining.
    mkdir -p "$WORK/zold" "$WORK/znew"
    git -C "$REPO" show "$REF:zsh_configs/.zshrc"    > "$WORK/zold/.zshrc"
    git -C "$REPO" show "$REF:zsh_configs/.zprofile" > "$WORK/zold/.zprofile"
    cp "$REPO/zsh_configs/.zshrc" "$REPO/zsh_configs/.zprofile" "$WORK/znew/"
    local snapshot='print "== ALIASES"; alias | sort
        print "== FUNCTIONS"; for f in ${(ok)functions}; do print -r -- "-- $f"; functions $f; done
        print "== PATH"; print -l $path; print "== OPTIONS"; setopt'
    for v in zold znew; do
        ZDOTDIR="$WORK/$v" zsh -l -i -c "$snapshot" > "$WORK/$v.txt" 2>&1
    done
    if diff -q "$WORK/zold.txt" "$WORK/znew.txt" > /dev/null; then
        echo "SAME  shell: aliases, function bodies, PATH and options unchanged"
    else
        echo "DIFF  shell (< old, > new):"
        diff "$WORK/zold.txt" "$WORK/znew.txt" | grep '^[<>]' | sed 's/^/      /'
        return 1
    fi
}

# ── main ────────────────────────────────────────────────────────────────────
trap '[[ -d "$WORK" ]] && rm -rf "$WORK"' EXIT
case "${1:-}" in
    --suite) run_suite ;;
    --skhd)  check_skhd ;;
    --shell) check_shell ;;
    --compare)
        COMPARE_OLD=$2 COMPARE_NEW=$3
        [[ "$COMPARE_NEW" == /* ]] || COMPARE_NEW="$REPO/$COMPARE_NEW"
        shift 3
        check_script "$(basename "$COMPARE_NEW")" "$@" ;;
    ""|-h|--help) sed -n '3,33p' "$0" | sed 's/^# \{0,1\}//' ;;
    *)       check_script "$@" ;;
esac

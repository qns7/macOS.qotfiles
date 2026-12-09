#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# tests/lint.sh — static checks for the whole repo. Runs nothing, changes
# nothing; also runs on GitHub (.github/workflows/checks.yml).
#
#   1. bash -n and shellcheck on every tracked shell script
#   2. scripts started with launchd's short PATH (sketchybar plugins, launch
#      agents) that call one of our ~/bin scripts by bare name must load
#      lib/common.sh first — the PATH there has no ~/bin
#   3. cliclick positions must be absolute (=x,=y) or relative (+x,+y):
#      a plain -100 is read as "100 to the left", which breaks on a display
#      at negative coordinates
#   4. JSON and plist files parse
#
# Exit 1 if anything fails. Works with macOS's /bin/bash 3.2.
# ─────────────────────────────────────────────────────────────────────────────
cd "$(dirname "$0")/.." || exit 1
failed=0 section=0
fail() { echo "FAIL  $*"; failed=1; section=1; }
# done <summary> — end of a check: "ok" only if nothing in it failed
done_check() { (( section )) && echo "──    $1: failed" || echo "ok    $1"; section=0; }

# ── 1. syntax + shellcheck ──────────────────────────────────────────────────
LIST=$(mktemp)
trap 'rm -f "$LIST"' EXIT
{
    git ls-files | while read -r f; do
        [[ -f "$f" ]] && head -1 "$f" | grep -qE '^#!.*\b(ba)?sh\b' && echo "$f"
    done
    git ls-files 'lib/*.sh' 'sketchybar/items/*.sh'
} | sort -u > "$LIST"
while read -r f; do bash -n "$f" 2>&1 || fail "bash -n $f"; done < "$LIST"
if command -v shellcheck > /dev/null; then
    # via xargs, not --files-from: older shellcheck (e.g. on GitHub's runner) lacks it
    tr '\n' '\0' < "$LIST" | xargs -0 shellcheck -x || fail "shellcheck (see above)"
else
    fail "shellcheck not installed"
fi
done_check "syntax + shellcheck: $(wc -l < "$LIST" | tr -d ' ') shell files"

# ── 2. bare ~/bin names under launchd's PATH ────────────────────────────────
names=$(git ls-files bin_scripts | sed 's#.*/##; s/\.applescript$//; s/\.sh$//' | paste -sd '|' -)
short_path_scripts=$(git ls-files 'sketchybar/plugins/*.sh'; git ls-files bin_scripts/tmix-feedback-listener bin_scripts/custom_start)
n=0
for f in $short_path_scripts; do
    grep -q 'lib/common.sh' "$f" && continue
    n=$((n + 1))
    grep -nE "(^|[[:space:];&|(])($names)([[:space:];&|)]|$)" "$f" | grep -vE '^[0-9]+:[[:space:]]*#' \
        | grep -vE 'sketchybar --(add|set|subscribe|trigger)' \
        | sed "s#^#$f:#" | while read -r hit; do echo "FAIL  bare ~/bin command without lib/common.sh: $hit"; done | grep . && failed=1 section=1
done
done_check "launchd PATH: $n scripts without lib/common.sh checked"

# ── 3. cliclick coordinates ─────────────────────────────────────────────────
# a position after m: / c: / dc: … must start with =, + or - written as a
# literal relative move (+0,-1 style), or be "." (current position)
bad=$(git ls-files bin_scripts skhd sketchybar lib | xargs grep -nE 'cliclick[^|;&]*\b(m|c|dc|rc|tc|dd|du):[^=+.]' 2>/dev/null \
      | grep -vE 'cliclick (m|c):[+-][0-9]+,[+-][0-9]+' | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#')
# positions built by jq for cliclick: "c:\(…)" must be "c:=\(…)"
bad+=$(git ls-files bin_scripts skhd sketchybar lib | xargs grep -nE '"(m|c|dc|rc):\\\(' 2>/dev/null)
if [[ -n "$bad" ]]; then
    while IFS= read -r line; do echo "FAIL  cliclick needs =x,=y: $line"; done <<< "$bad"
    failed=1 section=1
fi
done_check "cliclick: positions absolute or relative"

# ── 4. config files parse ───────────────────────────────────────────────────
for f in $(git ls-files '*.json'); do
    python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$f" 2> /dev/null || fail "JSON $f"
done
if command -v plutil > /dev/null; then
    for f in $(git ls-files '*.plist'); do plutil -lint -s "$f" || fail "plist $f"; done
fi
done_check "JSON / plist files parse"

(( failed )) && { echo "── lint: FAILED"; exit 1; }
echo "── lint: all checks passed"

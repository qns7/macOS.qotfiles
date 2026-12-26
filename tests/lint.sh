#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# tests/lint.sh — static checks for the whole repo. Runs nothing, changes
# nothing; also runs on GitHub (.github/workflows/checks.yml).
#
#   1. bash -n and shellcheck on every tracked shell script; zsh -n,
#      Python, Node, Swift (-typecheck), and DragScroll C syntax for the others
#   2. scripts started with launchd's short PATH (sketchybar plugins, launch
#      agents) that call one of our ~/bin scripts by bare name must load
#      lib/common.sh first — the PATH there has no ~/bin
#   3. cliclick positions must be absolute (=x,=y) or relative (+x,+y):
#      a plain -100 is read as "100 to the left", which breaks on a display
#      at negative coordinates
#   4. JSON and plist files parse
#   5. no $(yabai … | jq …) || … — that || tests jq, not yabai
#   6. docs/hotkeys.md matches skhd/ and karabiner/karabiner.json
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
# the other interpreters: zsh, Python (parsed, no __pycache__ written), Node, Swift
has_swiftc=0
xcode-select -p > /dev/null 2>&1 && command -v swiftc > /dev/null 2>&1 && has_swiftc=1
for f in $(git ls-files); do
    [[ -f "$f" ]] || continue
    case "$f:$(head -1 "$f")" in
        zsh_configs/.z*:*|*'#!'*zsh*) zsh -n "$f" || fail "zsh -n $f" ;;
        *.py:*|*'#!'*python*)       python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f" || fail "python syntax $f" ;;
        *'#!'*node*)                if command -v node > /dev/null; then node --check "$f" || fail "node --check $f"; fi ;;
        *.swift:*)                  if (( has_swiftc )); then swiftc -typecheck "$f" || fail "swiftc -typecheck $f"; fi ;;
    esac
done
if (( has_swiftc )) && command -v clang > /dev/null 2>&1 && [[ -f tools/DragScroll/DragScroll/main.c ]]; then
    clang -fsyntax-only -Wall -framework ApplicationServices tools/DragScroll/DragScroll/main.c || fail "clang syntax tools/DragScroll/DragScroll/main.c"
fi
done_check "syntax + shellcheck: $(wc -l < "$LIST" | tr -d ' ') shell files; zsh / Python / Node / Swift / C syntax"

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
# Every position after m: / c: / dc: … (also inside jq strings that build
# them) must be absolute in both coordinates (=x,=y), a literal relative move
# in both (+0,-1), or "." (current position). Mixed (=100,-200) is flagged:
# the -200 would be read as a move.
bad=$(git ls-files bin_scripts skhd sketchybar lib | python3 -c '
import re, sys
tok = re.compile(r"(?<![A-Za-z0-9_$])(?:m|c|dc|rc|tc|dd|du):")
END = r"(?=$|[\s\"\x27;|&)])"
def rel(c): return re.match(r"[+-][0-9]+" + END, c) is not None      # +5 / -1, nothing glued on
def ok(x, y):
    if y is None: return re.match(r"\." + END, x) is not None             # c:. = here
    return (x.startswith("=") and y.startswith("=")) or (rel(x) and rel(y))
def split_pair(text):            # x up to the first comma outside ( ) and "…"
    depth, quoted = 0, False
    for i, ch in enumerate(text):
        if ch == "\"" and (i == 0 or text[i - 1] != "\\"): quoted = not quoted
        elif quoted: continue
        elif ch == "(": depth += 1
        elif ch == ")": depth -= 1
        elif depth == 0 and ch == ",": return text[:i], text[i + 1:]
        elif depth == 0 and ch in " \t\x27;|&": break
    return text, None
for path in sys.stdin.read().split():
    for n, line in enumerate(open(path, errors="replace"), 1):
        if line.lstrip().startswith("#") or ("cliclick" not in line and not re.search(r"\"(?:m|c|dc|rc|tc|dd|du):", line)):
            continue
        line = re.sub(r"\s#\s.*$", "", line)        # drop a trailing # comment
        for m in tok.finditer(line):
            x, y = split_pair(line[m.end():])
            if not ok(x, y):
                print(f"{path}:{n}: {line.strip()[:150]}")
                break
')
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

# ── 5. yabai's exit status hidden behind jq ─────────────────────────────────
# x=$(yabai -m query … | jq …) || exit — the || sees jq's status, 0 even on
# empty input, not yabai's "could not locate window": a window that has
# closed slips through (place_on_mouse_display, review 2026-12-11). Ask
# yabai on its own first, then jq. jq -e (status from the result) is fine.
bad=$(git ls-files bin_scripts skhd sketchybar lib | python3 -c '
import re, sys
for path in sys.stdin.read().split():
    for n, line in enumerate(open(path, errors="replace"), 1):
        if line.lstrip().startswith("#"):
            continue
        for m in re.finditer(r"\$\(\s*yabai\b", line):
            i, depth, quote = m.end(), 1, None       # find the matching ")"
            while i < len(line) and depth:
                ch = line[i]
                if quote:
                    if ch == quote: quote = None
                elif ch in "\"\x27": quote = ch
                elif ch == "(": depth += 1
                elif ch == ")": depth -= 1
                i += 1
            body, rest = line[m.end():i - 1], line[i:]
            if (re.search(r"\|\s*jq\b", body)
                    and not re.search(r"\|\s*jq\b[^|\x27]*\s(-[a-z]*e[a-z]*|--exit-status)\b", body)
                    and re.match(r"\"?\s*\|\|", rest)):
                print(f"{path}:{n}: {line.strip()[:150]}")
')
if [[ -n "$bad" ]]; then
    while IFS= read -r line; do echo "FAIL  \$(yabai … | jq …) || checks jq, not yabai: $line"; done <<< "$bad"
    failed=1 section=1
fi
done_check "yabai's exit status not hidden behind jq"

# ── 6. docs/hotkeys.md is up to date ────────────────────────────────────────
python3 tools/hotkeys_doc.py --check || fail "docs/hotkeys.md out of sync with skhd/ or karabiner/"
done_check "docs/hotkeys.md matches skhd/ and karabiner/"

(( failed )) && { echo "── lint: FAILED"; exit 1; }
echo "── lint: all checks passed"

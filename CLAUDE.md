# Agent guide — ~/.config (public: github.com/qns7/macOS.qotfiles)

`AGENTS.md` and `GEMINI.md` are links to this file: Claude Code, Gemini
(Antigravity / Gemini CLI) and ChatGPT Codex follow the same rules. If your
tool did not load it by itself, read it in full before doing anything.

## What this is

My keyboard-driven macOS setup. A key press travels:
QMK (Q1, `qmk/`) → Karabiner-Elements (`karabiner/`) → skhd (`skhd/`) →
scripts (`bin_scripts/`, shared `lib/common.sh`) → yabai / sketchybar /
cliclick / LinearMouse. README.md explains the whole setup.

Two traps:
- Keys sent with `skhd -k` never pass through Karabiner, and skhd ignores them
  while a `.blacklist` app (iTerm2, Ghostty, …) is in front — call the command
  directly where you can.
- sketchybar plugins and launch agents run with launchd's PATH (no `~/bin`):
  load `lib/common.sh` before calling our scripts by name.

## Working together (Claude, Gemini, Codex)

- One agent at a time, one after the other. In parallel only when I approved
  it beforehand.
- Before you start: read the latest entry in
  `~/Developer/macos-setup-handover.md` (outside the repo) and `git log` since
  then. Check the other agent's claims against the code before building on
  them, and say what you checked. Earlier background, read when needed:
  `~/Developer/macos-setup-session-report.md` (the big refactor; treat its
  "verified" claims with care), `macos-setup-review-gemini.md` and
  `-gemini-2.md` (Gemini's reviews, findings F1–F29, N1–N12), the
  whiteboard PDF there. Open ideas and things decided against:
  `docs/ideas.md`.
- When you stop: add a dated entry there — what you did (commit range), how
  you verified it, what is open, questions for me. Improvements you looked at
  but didn't do go to `docs/ideas.md`, with the reason.

## Rules

- Only touch git-tracked files (`git ls-files`); the repo is an allow-list
  (`.gitignore`). Never open ignored folders (e.g. `gh/`, `weechat/`): they
  hold tokens and passwords.
- Don't run scripts, hotkeys or services that move windows, click, restart
  yabai / skhd / sketchybar or change system settings — ask first. Read-only
  queries (`yabai -m query`), static checks and the test kit are fine.
- The repo is public: ask before every push. No force-push, no history rewrite.
- Don't stage changes you didn't make (e.g. my uncommitted
  `linearmouse/linearmouse.json`).
- Never leave untracked files in the repo: `ug` commits with `git add --all`.
  Scratch files go to your own temp folder.
- Work on your own branch (`claude/…`, `gemini/…`, `codex/…`). Merging into
  main makes it live (the scripts run from here): fast-forward only, after my
  OK. Claude's app sessions keep worktrees in `.claude/worktrees/` (ignored).
- Small commits, one root cause each, in the repo's style:
  `YYYY-MM-DD HH:MM:SS · <top-level folders>` plus a body saying why.
  No `Co-Authored-By:` trailers (enforced by `githooks/commit-msg`).

## Checks (run before every commit)

- `tests/lint.sh` — bash -n, shellcheck, `~/bin` under launchd's PATH,
  absolute cliclick positions, JSON / plist. Also runs on GitHub for every push
  (`.github/workflows/checks.yml`, plus gitleaks and the suite's pinned rules).
- `tests/run.sh <script> <fixture> [VAR=value …]`, `--suite`, `--skhd`,
  `--shell` — old vs. new against fake commands (see `tests/README.md`).
  Run it from bash, not zsh (zsh doesn't split `$args`). `/bin/bash` is 3.2.
- After skhd / Karabiner edits: `python3 tools/hotkeys_doc.py`
  (regenerates `docs/hotkeys.md`).

## Lessons from earlier sessions (keep them)

- **Trace before fixing desk bugs.** For hotkey / mouse / focus bugs I see at
  the desk, first record a read-only trace while I reproduce it (`cliclick
  p:.`, yabai's focused window, front app, every ~30 ms), then fix. A fix from
  code reading alone once changed nothing; the trace found the real cause
  (an invisible sticky window) in minutes. Make sure test fixtures hold such
  real-world oddities (invisible / sticky windows).
- **Never call stubbed tools by hand.** Test the fake `cliclick` / `yabai` /
  `skhd` only through `tests/run.sh`, or by absolute path
  (`tests/stubs/cliclick`) inside a `#!/bin/bash` script with `set -e` —
  never by bare name, never in a `&&` / `;` chain in the interactive shell.
  Once a broken chain fell through to the real cliclick and clicked my screen
  four times.
- **Talk plainly, answer last.** I read only an agent's final message: do the
  tool calls first, then one complete answer (what you checked, changed,
  what's open, what you need from me). Ask before every push.

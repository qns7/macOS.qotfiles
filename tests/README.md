# tests — prove a change does what you meant, and nothing else

Before committing a change to a script, run it **old vs. new**: the last
commit against the file as it is now. Scripts run against fake commands, so
nothing moves on screen and nothing gets launched.

```bash
tests/lint.sh                              # static checks (fast, no old vs. new)
tests/run.sh --suite                       # all checks in suite.txt
tests/run.sh --skhd                        # every skhd binding, old vs. new
tests/run.sh --shell                       # aliases, function bodies, PATH, options
tests/run.sh bin_scripts/quit_script base FRONT_APP=Firefox   # one script
```

Each check prints `SAME` or `DIFF` plus the steps that changed. A `DIFF` is
fine when it's the change you meant — the point is that you see it.

Old vs. new forgets a fix once it is committed (then old = new). So a check in
`suite.txt` can also pin what must happen: `EXPECT='regex'` (some line of the
new run matches) and `NOT='regex'` (no line does), each repeatable, `grep -E`
on the new log. A miss prints `FAIL`, the rule and the whole log; the summary
counts them as "expectations met". Each pinned check has a comment above it
naming the fix it guards. Tip: `NOT='.'` on any check prints its log.

**The fake mouse** (`stubs/.mouse.sh`) starts at `MOUSE_POS` (default
1280,720) and follows every `cliclick` move or click; the fake `cliclick_focus`
moves it to the focused window's centre. `cliclick p`, `mouse_display` and
`yabai … --display mouse` answer from where it is now (`MOUSE_DISPLAY` only
says where it starts). `MOUSE_USER_MOVE='N:x,y'` plays the user: the mouse
is at x,y when the script reads it the Nth time. Every log ends with `mouse at x,y`, so where the mouse
ends up can be pinned: `EXPECT='^mouse at 3460,603$'`.

**Windows that go away:** once the log contains `YABAI_AFTER` (e.g.
`'cmd - q'`), the windows in `YABAI_GONE` (ids) are gone and `YABAI_FOCUS`
(an id) has the focus (`stubs/.windows.sh`).

**App type:** the fake `lsappinfo` says every app is a normal one
(`Foreground`); `LSAPPINFO_TYPE=UIElement` makes it a menu-bar app,
`LSAPPINFO_PREFIX_200E=1` requires a leading U+200E in `-app` (WhatsApp), and
`LSAPPINFO_FRONT_PID=<pid>` sets the frontmost PID for `lsappinfo front`.

**Processes:** the fake `pgrep` finds the names in `PGREP_RUNNING` (also as
part of a longer name or path), until `PGREP_STOP_AFTER` appears in the log;
the fake `ps` finds no process, unless `PS_ETIME` is set — then every pid runs
and started that long ago (`PS_ETIME=00:03`: a fresh launch for
place_on_mouse_display) — or `PS_LINES` is set for `ps -axo` scans (with
`@SECONDARY_UD@` expanded to `$CHATGPT_SECONDARY_USER_DATA`, until
`PS_STOP_AFTER` appears in the log).

| Path | What |
|---|---|
| `run.sh` | the runner (options are explained at the top of the file) |
| `lint.sh` | static checks of the whole repo: `bash -n`, shellcheck, `~/bin` names under launchd's PATH, absolute cliclick positions, JSON/plist, no `$(yabai … \| jq …) \|\|` — also run on GitHub for every push (`.github/workflows/checks.yml`, plus gitleaks) |
| `suite.txt` | the list of checks, one per line: script, scenario, fake state — also run on GitHub for every push, where its EXPECT / NOT rules are what counts (old = new there) |
| `stubs/` | fake `yabai`, `cliclick`, `sketchybar`, `osascript`, `skhd`, `curl`, … — they only log what a script would do |
| `fixtures/` | yabai states: `base` (external display focused), `builtin`, `single` (laptop only), `empty`, `fullscreen`, `fsfocused`, `clamshell` (lid closed: no built-in display), `emptytarget` (empty visible space on display 2), `leftexternal` (external display left of the built-in one: negative x), `quicklook` (Finder's Quick Look panel focused, 0×0 frame), `staleframe` (focused window reported on display 2 with its old frame on display 1), `totalmix` (TotalMix FX main window focused on display 2), `deepl` (DeepL web app window off-centre + already-centred on display 1), `soundid` (the same with SoundID Reference), `minimized` (ChatGPT's only window minimised; its invisible tooltip window, role AXHelpTag, still listed — as in `base`), `otherspace` (the same window on space 2), `noax` (WhatsApp on space 2 and Claude on space 1 + hidden sticky window on space 3 with `has-ax-reference: false`), `chatgpt` (two concurrent ChatGPT instances: primary PID 2797 window 279 focused on space 1 + tooltip 1000, secondary PID 2808 window 280 on space 2), `displayrule` (Thunderbird compose windows on the wrong display / off-screen / at the laptop size, a Save Message dialog, TextEdit and SoundID Reference windows: `lib/common.sh` display_rule; Firefox windows off-screen / hanging off the bottom / fine, for the safety net of running apps) |
| `skhd_bindings.py` | turns the skhd files into one line per binding |

**Safety:** before running, every script copy is rewritten so commands go to
the fakes; if a full path to a real program is still left, the check refuses to
run (`GATE`). Window titles in `fixtures/` are neutral placeholders.

**Old vs. a specific commit:** `REF=<commit> tests/run.sh --suite`.
**Shared helpers:** scripts load `lib/common.sh` from this checkout (old: from
the last commit / `REF`), so a change to a helper shows up as a `DIFF` too.
**After a rename or merge:** `tests/run.sh bin_scripts/new base OLD=bin_scripts/old`.

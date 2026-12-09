# tests — prove a change does what you meant, and nothing else

Before committing a change to a script, run it **old vs. new**: the last
commit against the file as it is now. Scripts run against fake commands, so
nothing moves on screen and nothing gets launched.

```bash
tests/run.sh --suite                       # all checks in suite.txt
tests/run.sh --skhd                        # every skhd binding, old vs. new
tests/run.sh --shell                       # aliases, function bodies, PATH, options
tests/run.sh bin_scripts/quit_script base FRONT_APP=Firefox   # one script
```

Each check prints `SAME` or `DIFF` plus the steps that changed. A `DIFF` is
fine when it's the change you meant — the point is that you see it.

| Path | What |
|---|---|
| `run.sh` | the runner (options are explained at the top of the file) |
| `suite.txt` | the list of checks, one per line: script, scenario, fake state |
| `stubs/` | fake `yabai`, `cliclick`, `sketchybar`, `osascript`, `skhd`, `curl`, … — they only log what a script would do |
| `fixtures/` | yabai states: `base` (external display focused), `builtin`, `single` (laptop only), `empty`, `fullscreen`, `fsfocused` |
| `skhd_bindings.py` | turns the skhd files into one line per binding |

**Safety:** before running, every script copy is rewritten so commands go to
the fakes; if a full path to a real program is still left, the check refuses to
run (`GATE`). Window titles in `fixtures/` are neutral placeholders.

**Old vs. a specific commit:** `REF=<commit> tests/run.sh --suite`.
**After a rename or merge:** `tests/run.sh bin_scripts/new base OLD=bin_scripts/old`.

# Ideas for later

Improvements that were looked at but deliberately not done yet, with the
reason — so the next round (by me, Claude or Gemini) starts from here instead
of from scratch. When one is done, delete it here and say so in the commit.

## Small, but needs testing at the desk

- **`open_or_focus` with one app's windows on several spaces** (2026-12-28).
  The desk trace fix only re-picks the top window *within* the target space
  (off-space yabai order is static; it is right again once the space is
  visible). If Firefox has windows on space 2 and space 3, which space it
  goes to is still yabai's first window, not the one used last. Not done:
  the user keeps one app's windows on one space. If that changes: a
  `window_focused` yabai signal writing an MRU list (`/tmp/window_mru`) and
  `open_or_focus` picking from it. **Do not** use
  `CGWindowListCopyWindowInfo([.optionAll])` for this (not z-order;
  `8572e12`/`606c7b0`, reverted).
- **`alt + cmd - e` onto an empty space: once, nothing got the focus**
  (desk trace 2026-12-11, review B7: 1 of 11 jumps). The mouse arrived on
  the empty laptop space, but the desktop was never activated — Claude on
  the other display kept the focus until the next key, 21 s later. Most
  likely `visible_space_is_empty` saw a window there for a moment and the
  script took the "not empty" branch (focus not on the target → nothing).
  Not seen again in the same session. The user notes it (time, what was on
  screen) if it shows up; then trace with the extra-windows loop (visible
  windows missing from their space's list) before changing anything.
  The older B7 suspicion — yabai's *focused* display staying the old one
  after the jump, so `alt + cmd - w / 1 / 2 / d` act on the wrong display —
  didn't hold: focus moved over every other time, and `w`, `1`, `d` all
  stayed on the laptop. (The original `alt + cmd - d` incident predates
  reveal_desktop's modifier-free click.)
- **A read-only desk-trace tool in `tools/`**: the 2026-12-11 sessions
  wrote the trace ad hoc each time (mouse, yabai's focused / mouse display,
  spaces, focused window, front app, the commands skhd started, hidden
  apps, yabai signals, visible windows missing from their space's list —
  on change only, one loop each). A copy lives in the side-session notes
  folder (`desk-trace.zsh`). Worth adding if traces stay the way desk bugs
  get fixed; it's zsh (for `$EPOCHREALTIME`), which lint's shellcheck
  doesn't cover.
- **DragScroll upstream**: the event-tap re-enable fix (commit 756f4ac) is
  generic — could go to emreyolcu/drag-scroll as a pull request.
  (LinearMouse 0.13 has `pointer.redirectsToScroll`, maybe a DragScroll-like
  feature; off in both schemes. Worth a look before any more DragScroll work.)
- **`bin_scripts/keylight` CLI subcommands** (2026-12-13): today `keylight`
  only has `toggle` (`F13`), `boost` (`shift - F13`), and `set [0-100]`
  (`fn - b`). Easy future additions if wanted from the terminal: explicit
  `on` / `off`, colour temperature `temp <2900-7000>` (converting Kelvin to
  mireds `143–344`, like `tools/DeskLight`), `status` (print current on/off,
  `%`, `K`), and optional mDNS (`elgato-key-light-*.local`) fallback if
  IPv4 `$KEYLIGHT_URL` is briefly unreachable.

## Bigger — probably not worth it now

- **Karabiner config generated from a short spec**: would keep descriptions
  and German key labels right by construction, but edits made in Karabiner's
  own settings window would be overwritten. `tools/hotkeys_doc.py` already
  keeps the docs honest (active vs. switched-off rules).
- **Hammerspoon** in place of skhd + glue scripts: one process, lower latency,
  native window / mouse / Accessibility APIs. Large rewrite of a setup that
  works; only worth it as a whole (see README, "Kept in mind").
- **FlashSpace** instead of yabai's scripting addition (SIP stays on, no
  `razpatch`): changes how spaces behave — a different setup, not a fix.

- **Fixed sleeps on everyday keys → wait for the state** (review
  2026-12-11). The tools themselves are near their floor (measured on the
  laptop: bash + lib/common.sh 3 ms, zsh -c 4 ms, jq 3 ms, `mouse_guard`
  ~3 ms, a yabai query 5–15 ms, sketchybar query 4 ms; cliclick ~30 ms and
  osascript ~30 ms per call). What a press still waits for is mostly fixed
  `sleep`s: `ctrl - down` 0.93 s, `ctrl + alt - down` / `fn + alt - k`
  0.37 s, `ctrl + cmd - e` 0.21 s, `ctrl + alt - v` 0.37 s, `shift - f14`
  0.73 s (cold start only), `show_desktop` 0.37 s,
  `move_current_window_to_display` 0.31 s, `quit_script`'s empty-space
  path 2 × 0.37 s, `change_and_focus_display` / `cycle_fullscreens…`
  0.1–0.3 s. Each sleep stands for "until macOS has done X"; waiting for X
  with `poll` ends as soon as it is true — what c78bdf6 / the quit_script
  rework did (close a window: 3.0–3.7 s → ~2.3 s). Gain: roughly half of
  each sleep, per press. Cost: one key at a time, each with a desk trace
  to see what X is and how long it really takes (a sleep that is too short
  fails silently). Start with the keys pressed most.

## Decided against (with the reason)

Ideas that were looked at and dropped — kept so the reasoning can be
revisited instead of rediscovered.

- **`thunderbird_start` using `create_and_focus_new_space`** (2026-12-11).
  Only two lines are really shared (`yabai -m space --create` + focus the
  last space). The shared script would add what Thunderbird doesn't need:
  a desktop click, unhiding *every* hidden app and centring the mouse
  (`reveal_desktop`) — a side effect on every cold start, while Thunderbird
  opens on that space right away anyway. It also creates the space on
  yabai's focused display, whereas `thunderbird_start` first focuses the
  mouse's display. The old reason (the desktop click became a ctrl + click
  while `ctrl - b` was held) is gone since 1628640, but these remain.
  Revisit if `create_and_focus_new_space` ever gets a "no desktop click"
  option and a "mouse's display" option.
- **Moving the `sleep 3` out of the sketchybar status plugins** (2026-12-11).
  cfwarp, elgato, kb, logi, remote and viscosity wait 3 s on every
  `apps_changed` before asking `pgrep` (fn no longer does). Cost: six
  sleeping background processes per app start/quit — practically nothing.
  Visible effect: the item's colour lags up to 3 s when its app is started
  or quit some other way than its click (after a click, the click script
  sets the colour itself; elgato and logi also re-run their plugin).
  Moving the wait into the `click_*.sh` scripts would save nothing
  measurable but risk a wrong state: an app that just quit can still be in
  `pgrep` when `apps_changed` fires, and nothing would correct it later.
  Revisit only if the 3 s lag bothers in practice — then trace first how
  long `pgrep` really needs after `apps_changed` (start / quit an app via
  Spotlight).
- **Fixed sleeps in `custom_wake` → wait for a condition** (2026-12-11).
  It runs at login, on external display changes, or by hand, and its waits are
  mostly pacing between MIDI messages and app steps whose "ready" state
  can't be observed (SoundID's audio engine after its window appears, the
  `sleep 4`; what TotalMix does with them). The parts that *can* be
  observed already use `wait_for` (apps stopped, coreaudiod, the Babyface,
  SoundID's output). Saving a second or two once per wake isn't worth the
  risk of a half-set-up audio chain. Revisit only if it fails in practice.
- **`open_or_focus --cold-start` → wait for the first window** (2026-12-11).
  Only two hotkeys use it (`ctrl - a` foobar2000 1.37 s, `ctrl + alt - s`
  System Settings 1 s), and only when the app isn't running yet — rare.
  The option exists because these apps' first window isn't found reliably
  on launch, so "wait for a window" is exactly the condition that's flaky
  here. Revisit if a cold start of either misbehaves — trace it first.
- **Remaining `skhd -k` bounces → direct calls** (2026-12-11). Three are
  left: `alt + cmd - #` / `alt + cmd - +` → `fn + alt - #` (MacBook speakers
  at 50 %), `ctrl + alt - e` → `ctrl - down` (Karabiner window 1800 × 1131,
  centred), and `fn - space` → `space` (on purpose: OBS's `space` block applies).
  Each costs one extra `skhd -k` process (~10–20 ms), and the `.blacklist`
  doesn't break them (the original key doesn't fire there either). Direct
  calls would need a script per command or the command line twice — the
  bounces exist to avoid exactly that. Revisit if a bounce misbehaves, e.g.
  when its target key gets an app-specific variant. (Seen on the way:
  `ctrl - down` and `fn - k` run the same command but wait 0.73 s vs.
  0.37 s before centring.)
- **Dropping `close_window`'s bar refreshes** (2026-12-11). It triggers
  `space_refresh` right after a close and again 1.73 s later. Probably
  redundant: `space_info` already updates on sketchybar's own
  `space_windows_change`, yabai's `window_destroyed` signal (which sends
  `space_refresh`) and `apps_changed` (an app quitting after its last
  window). But each extra refresh only re-runs `space_info` once (the audio
  plugin exits early), so removing them saves nothing noticeable and risks a
  stale bar in some case not seen yet. Revisit if the bar flickers or lags
  after a close.
- **Merging the bar's queries** (review 2026-12-11). `space_info.sh`
  could take the current space's windows from the full list (4 yabai
  queries → 3), `percentages.sh` read `df` once instead of three times,
  `batt.sh` `pmset` once instead of twice. Measured: 2–15 ms per refresh;
  the four 30-s items together cost ~0.1 s of work per 30 s. Not
  noticeable, not on battery either. Revisit only together with other
  work in those files.
- **`show_desktop` clicking with ctrl still held** (review 2026-12-11).
  Its desktop click can arrive as ctrl + click (context menu);
  `click_without_modifiers` would avoid that. The script's comment says it
  is harmless there and it was never seen to misbehave. Revisit if a
  context menu ever pops up after `fn - d` / `ctrl + shift - d`.
- **A CoreAudio listener for the audio item** (2026-12-11): a small helper
  that turns default-output and volume changes into `sketchybar --trigger`.
  The bar would learn about every device switch at once — today the device
  name is reread on `space_refresh` / `volume_change`, so a switch without
  either shows the old device until the next window or space change. Even with
  `tools/display_watcher` now in place as a Swift launch agent, adding a
  separate CoreAudio listener isn't worth it for a label that's late by seconds
  at most and never noticed as a problem. Instead the output hotkeys (`fn - #`,
  `fn + alt - #`) trigger `space_refresh` themselves. Revisit if the bar is
  seen showing a stale device in practice (plugging in headphones, the
  Babyface coming and going).
- **`ctrl - down` / `fn - k` keeping a built-in window on the built-in
  display** (review 2026-12-11, B6). Both `--move abs:0:0` first — the
  primary display's origin, at the desk the external one — so a window on
  the laptop screen ends up there, laptop-sized and centred. Desk check
  2026-12-11: that's what it's meant to do.
- **Anchoring open_or_focus's signal filter** (`^…$`, review 2026-12-11,
  B8). Unanchored, `[cC][oO][dD][eE]` also matches "Xcode". Since 3c7037a
  the signal lives 20 s at most, so this only matters if another app with
  the name inside its own opens a window in those seconds. Anchoring needs
  every yabai name exact (`OBS` vs `OBS Studio`, WhatsApp's invisible
  U+200E) and could only be checked by cold-starting each app; a wrong
  name would silently stop the focus-and-mouse step for that app.
- **`focus_follows_mouse autoraise` on Logi Tune** (2026-12-13).
  `/Applications/Logi Tune.app` (v3.15.96) sets `LSUIElement = true`
  (`ApplicationType = UIElement`), so yabai skips observing it
  (`has-ax-reference = false`, `has-focus = false`, `can-resize = false` in
  live query). Because yabai never knows when Logi Tune takes focus, moving
  the mouse onto or off it cannot trigger `focus_follows_mouse autoraise`.
  We won't edit a signed third-party app's `Info.plist`; instead, clicking
  the SketchyBar `CAM` item while orange brings Logi Tune back to the front,
  and `ctrl + cmd - q` quits it when done.
- **Deleting Time Machine local snapshots in `clean`** (2026-12-26).
  Checked live on `/Library/Preferences/com.apple.TimeMachine.plist` and
  `tmutil`: `Destinations.0.RESULT` stays `0` indefinitely after the last
  completed external backup — even while unplugged with newer unsynced local
  snapshots on `/System/Volumes/Data` — so gating `tmutil deletelocalsnapshots /`
  on `RESULT == 0` would wipe unsynced local snapshots. Meanwhile, macOS already
  prunes older synced snapshots automatically after each external backup,
  keeping only `ReferenceLocalSnapshotDate` (all `Purgeable: Yes`) for fast
  APFS incremental diffs, and `mole clean` intentionally treats local snapshots
  as report-only. Instead, `clean()` in `zsh_configs/.zshrc` prints a read-only
  Time Machine summary (last external backup + synced/unsynced local snapshot
  counts) after `mole clean`.
- **Karabiner `rcmd` mouse slowdown tweaks** (2026-12-30/31):
  - **`left_command` (or `left_option + left_command`) as the `0.37×` slowdown:**
    on the built-in MacBook keyboard, holding `left_command + right_command`
    hits a hardware matrix rollover limit that physically drops bottom-row `-`
    (`slash`), so `left_shift` is used instead.
  - **Stripping `left_shift` on `rcmd + m` (click) / allowing `left_shift` on
    `rcmd + n` (centre):** keeping `left_shift` on `rcmd + m` preserves
    `Shift + click` when needed; allowing `left_shift` on `rcmd + n` would
    shadow `shift + cmd + n` for little gain.
  - **Exempting `alt + right_command + #` (MacBook speakers) from mouse-right:**
    conflicts directly with `left_option` (`3.7×`) + `rcmd + #` (fast right);
    use `left_command` for `alt + cmd - #`.
  - **Stopping `left_option` + `rcmd` scrolling from double-scaling with
    LinearMouse (`3.7×` × `7.5×` = `27.75×`):** intentional — the user uses the
    warp-speed scroll; keep `left_option` passing through on `o/u/i/k/j/l`.

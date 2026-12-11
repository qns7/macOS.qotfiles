# Ideas for later

Improvements that were looked at but deliberately not done yet, with the
reason — so the next round (by me, Claude or Gemini) starts from here instead
of from scratch. When one is done, delete it here and say so in the commit.

## Needs me first

- **Remove `ctrl + alt + cmd - e`** (`skhd/window_space_and_display_management`),
  the old workaround for `alt + cmd - e` on empty spaces, once `alt + cmd - e`
  has proven itself (fixed 2026-12-10/11). It still has the old emptiness check
  (counts invisible windows) and a plain `cliclick c:.` while ctrl + alt + cmd
  are held (= ctrl + click). Then `python3 tools/hotkeys_doc.py`.

- **TotalMix over MIDI/OSC instead of its window.** `custom_wake` runs
  `tmx_hotkey f6`: open TotalMix FX, wait 1.37 s, press F6, quit it.
  TotalMix already listens to MIDI and OSC (`FollowMIDI`, `FollowOSC1` in
  `app_settings/TotalMix/rme.totalmix.default.xml`), and `skhd/q1_specific`
  already sends it MIDI notes (55 / 57) with `sendmidi`. If F6 is a snapshot
  recall, one `sendmidi` line would do it — no window, ~1.5 s faster, no
  mouse moves. **Blocked on:** what F6 does in TotalMix (and which MIDI note
  / OSC address does the same).
- **SoundID / TotalMix MIDI values**: what `cc 1 1`, `cc 2 1`, `cc 0 127`
  (SoundID) and notes 55 / 57 (TotalMix) switch — for the comments in
  `custom_wake` and `skhd/q1_specific`.
- **LinearMouse** (`linearmouse/linearmouse.json`, ctrl + button 3): runs
  `skhd -k 'fn - y'` while ctrl is still held, and skhd ignores it when a
  `.blacklist` app (iTerm2, Ghostty, …) is in front. `yabai --restart-service`
  directly would avoid both. (LinearMouse 0.13 rewrote this file into its
  new format and added `pointer.redirectsToScroll` — maybe the planned
  DragScroll-like feature; it is off.)

## Small, but needs testing at the desk

- **Fixed sleeps → wait for a condition** (`wait_for` / `poll` in
  `lib/common.sh`): `custom_wake`, `quit_script`, `ctrl + cmd - w`,
  `open_or_focus --cold-start`. The values were chosen by feel, and some
  states can't be observed (e.g. SoundID's audio engine being ready after its
  window appears), so each one needs trying — not a blind replacement.
- **`sleep 3` in the sketchybar status plugins** (cfwarp, elgato, fn, kb,
  logi, remote, viscosity) on every `apps_changed`: the delay is only needed
  right after their own click. Moving it into the `click_*.sh` scripts saves
  seven background sleeps per app launch — but an app quit elsewhere may still
  show in `pgrep` when `apps_changed` fires, so it needs testing.
- **Remaining `skhd -k` bounces** whose target is a longer command line
  (`alt + cmd - #`, `ctrl - down`, …) were kept so the command exists once;
  a small script per command would allow direct calls there too. (These
  bounces happen inside skhd, so the `.blacklist` doesn't matter for them:
  in a blacklisted app the original key doesn't fire either.)
- **Audio item**: a tiny CoreAudio listener (default-output and volume
  changes → `sketchybar --trigger`) instead of reading the volume with
  osascript on a `space_refresh` after the output device changed.
- **`thunderbird_start` could use `create_and_focus_new_space`**: it makes
  its own space because that script's desktop click used to become a
  ctrl + click (context menu) while ctrl from `ctrl - b` was held. Since
  1628640 the click carries no modifiers, so the duplicate could go — try
  `ctrl - b` with ctrl held at the desk first.
- **`alt + cmd - d` once moved the mouse to the built-in display** (2026-12-11):
  `quit_script` had just closed the last window of a space on the external
  display, then `alt + cmd - d` on that empty space. Not reproducible since;
  if it comes back, record a trace (mouse, focus, spaces) before changing
  `cycle_fullscreens_or_del_empty_spaces`.
- **Assertions in the test kit**: `tests/run.sh` proves old == new; a few
  expected-output checks (space_info on `clamshell`, open_or_focus for a
  two-word app, close_soundid with another app in front) would keep fixed bugs
  fixed even when both versions change. Also: the fake mouse doesn't follow
  `cliclick` moves, so `MOUSE_DISPLAY` means where the mouse starts.
- **DragScroll upstream**: the event-tap re-enable fix (commit 756f4ac) is
  generic — could go to emreyolcu/drag-scroll as a pull request.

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

# Ideas for later

Improvements that were looked at but deliberately not done yet, with the
reason — so the next round (by me, Claude or Gemini) starts from here instead
of from scratch. When one is done, delete it here and say so in the commit.

## Needs me first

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
- **Q1 fn layer**: README says it becomes the *ctrl* layer, but Karabiner maps
  left ctrl → fn for every keyboard, which would make `C(key)` arrive as
  fn + key. Check with Karabiner-EventViewer, then fix README ("Keyboard").
- **`zsh_configs/keyboard_info.txt`**: a few lines are outdated (`{` / `}` on
  fn - 7 / fn - 0, Downloads shortcut).
- **`st` alias** needs `speedtest-cli`, which isn't installed.
- **LinearMouse** (`linearmouse/linearmouse.json`, ctrl + button 3): runs
  `skhd -k 'fn - y'` while ctrl is still held, and skhd ignores it when a
  `.blacklist` app (iTerm2, Ghostty, …) is in front. `yabai --restart-service`
  directly would avoid both. (LinearMouse 0.13 rewrote this file into its
  new format and added `pointer.redirectsToScroll` — maybe the planned
  DragScroll-like feature; it is off.)
- **Two "Finder folder → iTerm" hotkeys** (`skhd/ctrl_hotkeys`): `ctrl + alt +
  cmd - t` (pastes the `cd` via the clipboard) and `ctrl + shift + alt - t`
  (types it) now do the same thing. Keep both, or one — using iTerm's own
  `write text` (as `fn - b` does) would avoid both the clipboard and typing.
- **ffmpeg twice in the Brewfile** (core and `homebrew-ffmpeg/ffmpeg`): they
  conflict on a fresh `brew bundle`. Uninstall the one you don't use; `ug`
  then drops it from the Brewfile.
- **TotalMix restore onto another Babyface**: the snapshot keeps the old
  serial inside the XML (only the file name gets `<serial>`); `app_settings
  restore` would need to swap it for the new unit's number.

## Small, but needs testing at the desk

- **Accessibility instead of pixel clicks**: `close_soundid` clicks 14 px into
  the window corner, `foobar_play` clicks 49 px above the bottom centre. A
  System Events "click button …" (find the button with Accessibility
  Inspector) works regardless of window position and scaling — and
  `foobar_play` wouldn't need to switch spaces at all.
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
- **`change_and_focus_display`**: if the other display's window doesn't cover
  its centre, the focus stays on the old display and `cliclick_focus` moves
  the mouse back there (Gemini, F19(5)). A fix (focus the display under the
  mouse first) changes how the jump feels — try it at the desk.
- **Assertions in the test kit**: `tests/run.sh` proves old == new; a few
  expected-output checks (space_info on `clamshell`, open_or_focus for a
  two-word app, foobar_play with another app in front) would keep fixed bugs
  fixed even when both versions change.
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

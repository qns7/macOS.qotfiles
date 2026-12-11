# Ideas for later

Improvements that were looked at but deliberately not done yet, with the
reason — so the next round (by me, Claude or Gemini) starts from here instead
of from scratch. When one is done, delete it here and say so in the commit.

## Needs me first

- **Delete the `ctrl + alt + cmd - e` note** (`skhd/window_space_and_display_management`).
  The old workaround for `alt + cmd - e` on empty spaces is switched off
  (`: return`, 2026-12-11); the note under it records the fix and the old
  command. Once `alt + cmd - e` has proven itself, delete the line and the
  note, then `python3 tools/hotkeys_doc.py`.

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

## Small, but needs testing at the desk

- **`alt + cmd - d` once moved the mouse to the built-in display** (2026-12-11):
  `quit_script` had just closed the last window of a space on the external
  display, then `alt + cmd - d` on that empty space. Not reproducible since;
  if it comes back, record a trace (mouse, focus, spaces) before changing
  `cycle_fullscreens_or_del_empty_spaces`.
- **DragScroll upstream**: the event-tap re-enable fix (commit 756f4ac) is
  generic — could go to emreyolcu/drag-scroll as a pull request.
  (LinearMouse 0.13 has `pointer.redirectsToScroll`, maybe a DragScroll-like
  feature; off in both schemes. Worth a look before any more DragScroll work.)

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
  It runs once per wake / display change, by hand, and its waits are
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
- **Remaining `skhd -k` bounces → direct calls** (2026-12-11). Four are
  left: `alt + cmd - #` / `alt + cmd - +` → `fn + alt - #` (MacBook speakers
  at 50 %), `ctrl + alt - e` → `ctrl - down` (Karabiner window 1800 × 1131,
  centred), `ctrl + alt - t` → `ctrl + alt - down` (Trash window centred),
  and `fn - space` → `space` (on purpose: OBS's `space` block applies).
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
- **A CoreAudio listener for the audio item** (2026-12-11): a small helper
  that turns default-output and volume changes into `sketchybar --trigger`.
  The bar would learn about every device switch at once — today the device
  name is reread on `space_refresh` / `volume_change`, so a switch without
  either shows the old device until the next window or space change. It
  would be the repo's first compiled code: Swift source, a build step and a
  launch agent running all the time, for a label that's late by seconds at
  most and never noticed as a problem. Instead the output hotkeys (`fn - #`,
  `fn + alt - #`) trigger `space_refresh` themselves. Revisit if the bar is
  seen showing a stale device in practice (plugging in headphones, the
  Babyface coming and going).

# Hotkeys

Generated from `skhd/` and `karabiner/karabiner.json` by `tools/hotkeys_doc.py`
(runs with every `ug`). Don't edit by hand — edit the config and its comments.

Key names: `0x29` ö · `0x27` ä · `0x21` ü · `0x1E` + · `0x2A` # · `0x2C` - ·
`0x2B` , · `0x2F` . · `0x32` < · `0x0A` ^ · `0x12` 1 · `0x13` 2 · `0x14` 3 · `0x4C` keypad enter ·
`0x53` / `0x54` Q1 keys P1 / P2 · hyper = ctrl + alt + cmd + shift

## General (`skhd/skhdrc`)

| Hotkey | Where | Action |
|---|---|---|
| `alt - delete` |  | delete the word to the right |
| `cmd - delete` |  | delete to the end of the line |
| `mute` |  | `SwitchAudioSource -m toggle` |
| `fn - 0x2A` |  | fn + # : output to SoundID Reference (the bar learns the new device at once) |
| `fn + alt - 0x2A` |  | fn + alt + # : MacBook speakers at 50 % |
| `alt + cmd - 0x2A` |  | alt + cmd + # : the same |
| `alt + cmd - 0x1E` |  | alt + cmd + + : the same |
| `hyper - e` |  | `open_folder ~/Developer` |
| `space` | in OBS Studio | *blocked* |
| `space` | elsewhere | *passes through* |
| `cmd - s` | in DeepL | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:=…` |
| `cmd - s` | elsewhere | *passes through* |
| `cmd - d` | in DeepL | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:=…` |
| `cmd - d` | in Foobar2000 | `sleep 0.21; cliclick $(yabai -m query --windows --window \| jq -r '.…` |
| `cmd - d` | elsewhere | *passes through* |
| `cmd - f` | in Foobar2000 | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:=…` |
| `cmd - f` | elsewhere | *passes through* |
| `alt + cmd - down` | in Finder | `osascript ~/bin/open_in_new_window.applescript` |
| `alt + cmd - down` | elsewhere | *passes through* |
| `alt + cmd - 0x0A` |  | App Exposé |
| `alt + cmd - 0x14` |  | Mission Control |
| `alt + cmd - tab` | in ChatGPT | switches between "Workers" |
| `alt + cmd - tab` | elsewhere | next window |
| `fn + alt - tab` |  | `skhd -k "hyper - tab"; sleep 0.07; win_grid fill; sketchybar --trig…` |

## Keychron Q1 keys (`skhd/q1_specific`)

| Hotkey | Where | Action |
|---|---|---|
| `f13` |  | `keylight toggle` |
| `shift - f13` |  | `keylight boost` |
| `shift + alt - f13` |  | *blocked* |
| `f14` |  | mute / unmute |
| `shift - f14` |  | show or send TotalMix FX behind other windows |
| `shift + alt - f14` |  | *blocked* |
| `0x53` |  | SoundID: FINAL (speakers) + max output |
| `0x54` |  | SoundID: Beyerdynamic (headphones) + max output |
| `shift - 0x53` |  | TotalMix: Snapshot 2 (STANDARD) |
| `shift - 0x54` |  | TotalMix: Snapshot 4 (ALL_ANLB) via 48V_MUTE (4 s silent 48 V warm-up + JBL reminder pill + SoundID headphones) |
| `shift + alt - 0x53` |  | free (was tmx_hotkey "f5") |
| `shift + alt - 0x54` |  | free (was tmx_hotkey "f7") |
| `f15` |  | Mission Control (QMK's KC_MCTL had problems with Karabiner) |
| `f16` |  | Spotlight |
| `f17` |  | Dictation |
| `f18` |  | Do Not Disturb |

## Blocked macOS shortcuts (`skhd/deactivation_of_stock_hotkeys`)

| Hotkey | Where | Action |
|---|---|---|
| `ctrl + alt + cmd - 0x1C` |  | invert colours (8) |
| `ctrl + alt + cmd - 0x2B` |  | reduce contrast (,) |
| `ctrl + alt + cmd - 0x2F` |  | increase contrast (.) |
| `ctrl + shift - f6` |  | move focus to the previous panel |
| `ctrl + shift + cmd - t` |  | add the selected Finder item to the Dock |
| `fn + shift - a` |  | Launchpad |
| `fn + ctrl - r` |  | return to previous size |
| `fn + ctrl - f` |  | fill |
| `alt - f14` |  | *blocked* |
| `alt - f15` |  | *blocked* |
| `cmd - h` |  | hide |
| `alt + cmd - h` |  | hide others |
| `cmd - m` |  | minimise |
| `alt + cmd - m` |  | minimise all |
| `shift + alt + cmd - q` |  | log out immediately |
| `shift + alt + cmd - backspace` | in Finder | *blocked* |
| `shift + alt + cmd - backspace` | elsewhere | *passes through* |
| `alt + cmd - backspace` | in Finder | *blocked* |
| `alt + cmd - backspace` | elsewhere | *passes through* |
| `cmd - y` | in Finder | *blocked* |
| `cmd - y` | elsewhere | *passes through* |

## Windows, spaces, displays (`skhd/window_space_and_display_management`)

| Hotkey | Where | Action |
|---|---|---|
| `ctrl - 0x2C` |  | ctrl + - : restart yabai (= fn - y) when window management acts up |
| `ctrl - up` |  | `win_grid fill` — replaces text-field "scroll page up" / Mission Control (off) |
| `ctrl - down` |  | 1800 × 1131 (built-in screen without the notch) at 0/0, then centre |
| `ctrl - left` |  | `win_grid left` |
| `ctrl - right` |  | `win_grid right` |
| `ctrl + cmd - up` |  | `win_grid top` |
| `ctrl + cmd - down` |  | `win_grid bottom` |
| `ctrl + cmd - left` |  | to the previous display, maximised |
| `ctrl + cmd - right` |  | to the next display, maximised |
| `ctrl - 0x21` |  | `win_grid top-left` |
| `ctrl - 0x1E` |  | `win_grid top-right` |
| `ctrl - 0x27` |  | `win_grid bottom-left` |
| `ctrl - 0x2A` |  | `win_grid bottom-right` |
| `ctrl + alt - down` |  | centre (macOS window management) |
| `fn - i` |  | `win_grid fill` |
| `fn - k` |  | 1800 × 1131, centred |
| `fn - j` |  | `win_grid left` |
| `fn - l` |  | `win_grid right` |
| `fn + cmd - i` |  | `win_grid top` |
| `fn + cmd - k` |  | `win_grid bottom` |
| `fn + cmd - j` |  | to the previous display |
| `fn + cmd - l` |  | to the next display |
| `fn - p` |  | `win_grid top-left` |
| `fn - 0x21` |  | `win_grid top-right` |
| `fn - 0x29` |  | `win_grid bottom-left` |
| `fn - 0x27` |  | `win_grid bottom-right` |
| `fn + alt - k` |  | centre |
| `alt + cmd - 0x12` |  | `yabai_space_on_display prev; del_empty_spaces; ~/bin/cliclick_focus` |
| `ctrl + alt + cmd - 0x12` |  | `yabai_space_on_display prev; ~/bin/cliclick_focus` |
| `alt + cmd - 0x13` |  | `yabai_space_on_display next; del_empty_spaces; ~/bin/cliclick_focus` |
| `ctrl + alt + cmd - 0x13` |  | `yabai_space_on_display next; ~/bin/cliclick_focus` |
| `alt + cmd - w` |  | new space |
| `ctrl + alt + cmd - w` | in System Settings | *blocked* |
| `ctrl + alt + cmd - w` | elsewhere | `move_current_app_to_new_space_and_focus` |
| `alt + cmd - d` |  | next fullscreen space, or remove empty spaces |
| `alt + cmd - e` |  | other display (release the keys quickly: clashes with drag-scrolling) |
| `ctrl + alt + cmd - e` |  | move current space to the other display |

## ctrl layer: apps and tools (`skhd/ctrl_hotkeys`)

| Hotkey | Where | Action |
|---|---|---|
| `ctrl - backspace` |  | forward delete |
| `ctrl - 1` |  | ChatGPT (last active profile) |
| `ctrl + cmd - 1` |  | `nowplaying-cli previous` |
| `ctrl - 2` |  | `open_or_focus "Claude"` — TODO: Claude's window sometimes starts hidden (may already be fixed by 2026-12-16 open_or_focus noax handling) |
| `ctrl + cmd - 2` |  | `nowplaying-cli togglePlayPause` |
| `ctrl - 3` |  | open_or_focus "Helium" |
| `ctrl + alt - 3` |  | open_or_focus "Antigravity" |
| `ctrl + cmd - 3` |  | `nowplaying-cli next` |
| `ctrl - 4` |  | = ctrl - p |
| `ctrl + cmd - 4` |  | `open_or_focus "DiffChecker"` |
| `ctrl - 5` |  | `open_or_focus "texmaker"` |
| `ctrl + cmd - 5` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 6` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 7` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 8` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl - q` |  | `open_or_focus "Notes"` |
| `ctrl + cmd - q` |  | `quit_script` — replaces macOS "lock screen" |
| `ctrl + alt - q` | in ChatGPT | quit only the front ChatGPT instance |
| `ctrl + alt - q` | elsewhere | *blocked* |
| `ctrl + alt + cmd - q` |  | *blocked* |
| `ctrl - w` |  | `open_or_focus "TextEdit"` |
| `ctrl + cmd - w` | in SoundID Reference | close SoundID window, then restore mouse/focus |
| `ctrl + cmd - w` | elsewhere | `~/bin/close_window` |
| `ctrl + alt - w` |  | `open_or_focus "Pages"` |
| `ctrl - e` |  | `open_folder ~/Shelf` — replaces text-field "end of line" |
| `ctrl + cmd - e` |  | Finder to the front |
| `ctrl + alt - e` |  | Karabiner-Elements |
| `ctrl - r` |  | `open_or_focus Reaper` |
| `ctrl + cmd - r` |  | `open_or_focus "DaVinci Resolve"` |
| `ctrl + alt - r` |  | `open_or_focus "Reminders"` |
| `ctrl + alt + cmd - r` |  | *blocked* |
| `ctrl + cmd - t` |  | `open_or_focus "texmaker"` — replaces Finder's "add to sidebar" |
| `ctrl + alt - t` |  | `open_folder --trash` |
| `ctrl + alt + cmd - t` |  | `osascript ~/bin/focused_finder_path.applescript && skhd -k "hyper -…` |
| `ctrl - z` |  | `open_or_focus "zoom.us"` |
| `ctrl - u` |  | *blocked* |
| `ctrl - o` |  | `open_or_focus "OBS"` — replaces text-field "new line after the cursor" |
| `ctrl - p` |  | `open_or_focus "PDFgear"` — replaces text-field "line up" |
| `ctrl + cmd - p` |  | `open_or_focus "Passwords"` |
| `ctrl + alt - p` |  | `open_or_focus "Pixelmator Pro"` |
| `ctrl - a` |  | `open_or_focus --cold-start 1.37 foobar2000` — replaces text-field "line start" |
| `ctrl + alt + cmd - a` |  | *blocked* |
| `ctrl - s` |  | `open_or_focus "Safari"` |
| `ctrl + cmd - s` |  | `open_folder /Volumes/Screenshots` |
| `ctrl + alt - s` |  | `open_or_focus --cold-start 1 "System Settings"` |
| `ctrl + alt + cmd - s` |  | *blocked* |
| `ctrl - d` |  | `mouse_dock` — replaces text-field "forward delete" |
| `ctrl + alt - d` |  | DeepL (web app) |
| `ctrl + alt + cmd - d` |  | `open_folder ~/Downloads` |
| `ctrl - f` |  | `k=$(mouse_guard keys 2>/dev/null); open_or_focus "Firefox"; sleep 0…` — replaces text-field "character forward" |
| `ctrl + cmd - f` | in TV | `skhd -k "fn - f"` |
| `ctrl + cmd - f` | elsewhere | *passes through* |
| `ctrl + alt - f` |  | `open_or_focus "Freeform"` |
| `ctrl + alt + cmd - f` |  | `open_or_focus "Feedback Assistant"` |
| `ctrl - h` |  | `open_or_focus "Helium"` — replaces text-field "backspace" |
| `ctrl + shift + cmd - h` | in ChatGPT | `~/bin/chatgpt_handover` |
| `ctrl + shift + cmd - h` | elsewhere | *passes through* |
| `ctrl - 0x29` |  | *blocked* |
| `ctrl - 0x32` |  | centre cursor on focused window |
| `ctrl + cmd - 0x32` |  | screenshot options (skhdrc) |
| `ctrl + alt - 0x32` |  | *blocked* |
| `ctrl + alt + cmd - 0x32` |  | *blocked* |
| `ctrl - y` |  | `skhd -k "ctrl + alt - y"; sleep 0.73; skhd -k "escape"` |
| `ctrl + alt + cmd - y` |  | `open_or_focus "Ipe"` |
| `ctrl - x` |  | Shottr area screenshot (also works from iTerm) |
| `ctrl + alt + cmd - x` |  | `open_or_focus "texmaker"` |
| `ctrl - c` |  | Shottr (hyper - o) |
| `ctrl + cmd - c` |  | show the time for 3.7 s |
| `ctrl + alt - c` |  | TRex OCR (hyper - c) |
| `ctrl + alt + cmd - c` |  | `open_or_focus Calculator` |
| `ctrl - v` |  | `open_or_focus "Visual Studio Code"` |
| `ctrl + cmd - v` |  | `open_or_focus "IINA"` |
| `ctrl + alt - v` |  | Windows App |
| `ctrl + alt + cmd - v` |  | OBS virtual camera |
| `ctrl - b` |  | `thunderbird_start` — replaces text-field "character back" |
| `ctrl + cmd - b` |  | *blocked* |
| `ctrl + alt - b` |  | *blocked* |
| `ctrl + alt + cmd - b` |  | *blocked* |
| `ctrl - n` |  | `threema_start` — replaces text-field "line down" |
| `ctrl + cmd - n` |  | `open_or_focus "WhatsApp"` |
| `ctrl + alt - n` |  | *blocked* |
| `ctrl - m` |  | `pgrep -x "FaceTime" >/dev/null && open_or_focus "FaceTime" \|\| { ope…` |
| `ctrl - 0x2B` |  | *blocked* |
| `ctrl - 0x2F` |  | *blocked* |
| `ctrl + alt - space` |  | Spotlight (0xB1) |
| `ctrl + alt + cmd - space` |  | *blocked* |
| `ctrl + shift - q` |  | Quick Note (hyper - n, skhdrc) |
| `ctrl + shift - w` |  | `~/bin/custom_wake` |
| `ctrl + shift - r` |  | `~/bin/radio` |
| `ctrl + shift - t` | in Finder | `echo -n "$(date +"%d.%m.%y" \| tr '[:lower:]' '[:upper:]')" \| pbcopy…` |
| `ctrl + shift - t` | elsewhere | `echo -n "$(date +"%H:%M, %d.%m.%y, %a" \| tr '[:lower:]' '[:upper:]'…` |
| `ctrl + shift - p` |  | `open_or_focus "Photos"` |
| `ctrl + shift - a` |  | restart AltTab when it misses windows (Firefox) |
| `ctrl + shift + cmd - a` |  | toggle AI agent status / quota dropdown |
| `ctrl + shift + cmd - s` | in ChatGPT | switch ChatGPT account profile |
| `ctrl + shift + cmd - s` | in Finder | open the selected Finder file in Shottr |
| `ctrl + shift + cmd - s` | elsewhere | *passes through* |
| `ctrl + shift + alt - s` | in ChatGPT | toggle ChatGPT concurrent / single mode |
| `ctrl + shift + alt - s` | elsewhere | *passes through* |
| `ctrl + shift - d` |  | holding ctrl on the desktop opens its context menu — that's fine |
| `ctrl + shift - y` |  | `skhd -k "cmd - l"; sleep 0.1; skhd -k "cmd - c"; sleep 0.1; skhd -k…` |
| `ctrl + shift - v` |  | paste the clipboard URL shortened |
| `ctrl + shift - b` |  | `~/bin/macos_background_noise` |
| `ctrl + shift - m` |  | restart Mouseless |
| `ctrl + shift - return` |  | menu bar on / off |

## fn layer: characters and tools (`skhd/fn_hotkeys`)

| Hotkey | Where | Action |
|---|---|---|
| `fn - 0x35` |  | esc |
| `fn - 0x0A` |  | ^ |
| `fn - 1` |  | *blocked* |
| `fn - 2` |  | ² (transient clipboard paste so it also works in Spotlight) |
| `fn - 3` |  | ³ (transient clipboard paste so it also works in Spotlight) |
| `fn - 4` |  | *blocked* |
| `fn - 5` |  | *blocked* |
| `fn - 6` |  | *blocked* |
| `fn - 8` |  | [ |
| `fn - 9` |  | ] |
| `fn - 0x1B` |  | ß → \ |
| `fn - 0x18` |  | ´ |
| `fn - tab` |  | *blocked* |
| `fn - q` |  | @  (also replaces Quick Note, switched off in System Settings) |
| `fn - w` |  | = ctrl + shift - w |
| `fn - e` |  | € |
| `fn - r` |  | used to send hyper - r, which nothing listens to (checked OBS and App Shortcuts) |
| `fn - t` |  | Strobe Tuner, centred |
| `fn - z` |  | *blocked* |
| `fn - u` |  | *blocked* |
| `fn - o` |  | *blocked* |
| `fn - 0x1E` |  | + → ~ |
| `fn - a` |  | blocked (replaces macOS Globe "focus Dock") |
| `fn - s` |  | blocked (replaces macOS Globe "Siri"; remapped to ctrl + shift - s in System Settings) |
| `fn - d` |  | = ctrl + shift - d; replaces macOS Globe "dictation" |
| `fn - g` |  | *blocked* |
| `fn - h` |  | blocked (replaces macOS Globe "show desktop") |
| `0x4C` |  | `~/bin/yabai_debug` |
| `fn - 0x32` |  | < → \| |
| `fn - y` |  | restart yabai |
| `fn + alt - y` |  | yabai: focus follows mouse with autoraise |
| `fn - x` |  | reload sketchybar |
| `fn - b` |  | set Key Light brightness (iTerm2 hotkey window) |
| `fn - m` |  | µ (replaces macOS Globe "focus menu bar") |
| `fn - 0x2C` |  | - : debug script |
| `fn - space` |  | plain space |

## Karabiner rules (checked top to bottom, the first match wins)

1. caps lock → ctrl when held, escape when tapped
   - held: left_control (lazy — only sent once another key is pressed) · tapped (≤250 ms): escape
   - foundation for all ctrl + … rules here and skhd's ctrl layer (physical ctrl is remapped to fn)
2. Q1 P3 (keypad 3) → right shift when held, return when tapped
   - Q1 right-column key P3 (next to the trackball): one-handed Shift & Return with the right hand
   - held: right_shift for F13/F14/P1/P2 secondary actions, Shift+scroll (horizontal), and Shift+click/drag
   - tapped (≤250 ms): return (fn + P3 sends S(KC_P3) → Shift + Return)
3. Media and special characters (fine brightness/volume, Hyper media, \, [ ])
   - alt + F1/F2 / F11/F12: quarter-step brightness & volume (shift + alt) · alt + F10: mute
   - hyper + J/K/L: rewind / play-pause / fast-forward (must stay above Right cmd mouse & ctrl + I/J/K/L)
   - fn + 7: \ (shift + alt + 7) · ctrl + 8/9: [ ] (alt + 5/6) on German layout
4. F19 (Esc) → keyboard backlight · fn + F19 → sleep (stops mpv first) · alt + F19 → display brightness on/off
   - physical Esc is remapped to F19 in simple_modifications
   - F19: keyboard_backlight (37 % ↔ off) · alt + F19: toggle_brightness (built-in 47 % ↔ off)
   - fn + F19: killall mpv, then pmset sleepnow
5. Hyper + mouse button 2 / 3 → TotalMix fader up / down (DT770 volume)
   - hyper + button2 / button3: ~/.local/bin/tmix-volume up / down
   - Kensington Expert: physical button4 is swapped to button2 in device simple_modifications
6. Shift + Kensington Expert top-left button (button 3) → toggle TotalMix FX (front / behind)
   - shift + button3 on Kensington Expert (vendor 1149, product 4128): runs ~/bin/toggle_totalmix (same as shift - F14)
   - opens / raises TotalMix FX + cliclick_focus if not focused; sends it behind other windows on its space if in front
   - works with left shift, right shift, or Q1 P3 held (optional: [] keeps hyper + button3 untouched)
7. Right cmd + keys → mouse (replaces Mouseless free mode)
   - rcmd + U/O/I/K/J/L: scroll left / right / up / down / up fast / down fast (+ left alt = warp-speed via Karabiner 3.7× + LinearMouse 7.5×, + left shift = 0.37× slow; excludes fn so fn + rcmd + I/J/K/L still tiles)
   - rcmd + M / , / .: left / middle / right click · rcmd + N: centre cursor on focused window (works with left alt speed boost)
   - rcmd + ö / - / ä / #: move cursor up / down / left / right (+ left alt = 3.7× fast, + left shift = 0.37× slow; must stay above ctrl + I/J/K/L)
8. ctrl + I/J/K/L → arrow keys
   - left_control + I/J/K/L → ↑ / ← / ↓ / → (optional: any — works with shift, alt, cmd)
   - must stay below Media (hyper + J/K/L) and Right cmd mouse
9. ctrl + T → iTerm2 hotkey window (hyper + T), then focus the window under the mouse
   - sends hyper + T (iTerm2's hotkey window toggle), then focuses the window under the mouse after 0.37 s
   - lives in Karabiner so it still closes/toggles the window when iTerm2 (in skhd .blacklist) is in front
10. ctrl + cmd + Y (German layout; key code z) → focus the window under the mouse · ctrl + cmd + X → bring TRex to the front
    - ctrl + cmd + Y (key code z): yabai -m window --focus mouse
    - ctrl + cmd + X: System Events brings TRex to the front
    - lives in Karabiner so it also works inside skhd's .blacklist apps (iTerm2, Ghostty, …)
11. fn + return → keypad enter (skhd cannot bind fn + return)
    - fn + return → keypad_enter (0x4C), bound to yabai_debug in skhd/fn_hotkeys
    - optional: any lets extra modifiers pass through
12. fn + V → hyper + V for OBS (virtual camera; an skhd fn - v binding never triggered it)
    - fn + V → hyper + V (OBS Studio virtual camera toggle)
    - workaround because skhd's fn - v binding never triggered OBS reliably (ctrl + alt + cmd - v still uses skhd)
13. Block macOS diagnostic chords (hyper + . / , / W: sysdiagnose, stackshot, Wi-Fi)
    - swallows ctrl + alt + shift + cmd + . / , / W (+ optional fn) at Karabiner's DriverKit layer before WindowServer sees them
    - prevents accidental sysdiagnose (screen flash + 2–5 min log dump), stackshot, and Wi-Fi diagnostics
    - stays below Right cmd mouse so rcmd + , / . (middle / right click) keeps working; skhd cannot block these reliably

Switched off (kept in `karabiner.json`, not active):

- left cmd tapped alone → Mouseless overlay on/off
  - switched off: Mouseless now handles left cmd tap natively without a Karabiner workaround
  - was: left_command tapped alone → open mouseless://toggle-overlay + focus window under mouse
- space → fn when held, space when tapped
  - switched off: experimental fn-on-spacebar mod-tap (≤250 ms tap → spacebar)
  - kept for reference; fn lives on the physical ctrl key (and Q1 MO(FN))
- hold left shift → trackball scrolls
  - switched off: Karabiner mouse_motion_to_scroll on left_shift (speed 1.0)
  - replaced by DragScroll (ctrl + cmd + mouse motion)
- tab → ctrl when held, tab when tapped
  - switched off: experimental ctrl-on-tab mod-tap (left_control when held, tab when tapped)
  - kept for reference; ctrl lives on caps lock
- arrow keys disabled (use ctrl + I/J/K/L)
  - switched off: training rule that drops physical up/down/left/right arrow keys
  - enable temporarily to force muscle memory onto ctrl + I/J/K/L

Simple modifications:

- `escape` → `f19`
- `grave_accent_and_tilde` → `non_us_backslash`
- `left_control` → `keyboard_fn`
- `non_us_backslash` → `grave_accent_and_tilde`

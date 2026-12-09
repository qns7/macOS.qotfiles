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
| `fn - 0x2A` |  | fn + # : output to SoundID Reference |
| `fn + alt - 0x2A` |  | fn + alt + # : MacBook speakers at 50 % |
| `alt + cmd - 0x2A` |  | alt + cmd + # : the same |
| `alt + cmd - 0x1E` |  | alt + cmd + + : the same |
| `hyper - e` |  | `open_folder /Users/q/Developer` |
| `space` | in OBS Studio | *blocked* |
| `space` | elsewhere | *passes through* |
| `cmd - s` | in DeepL | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:\…` |
| `cmd - s` | elsewhere | *passes through* |
| `cmd - d` | in DeepL | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:\…` |
| `cmd - d` | in Foobar2000 | `sleep 0.21; cliclick $(yabai -m query --windows --window \| jq -r '.…` |
| `cmd - d` | elsewhere | *passes through* |
| `cmd - f` | in Foobar2000 | `cliclick $(yabai -m query --windows --window \| jq -r '.frame \| "c:\…` |
| `cmd - f` | elsewhere | *passes through* |
| `alt + cmd - down` | in Finder | `osascript ~/bin/open_in_new_window.applescript` |
| `alt + cmd - down` | elsewhere | *passes through* |
| `alt + cmd - 0x0A` |  | `cliclick m:+0,+1 && cliclick m:+0,-1 && ~/bin/cliclick_focus && skh…` |
| `alt + cmd - 0x14` |  | `skhd -k "0xA0"; sleep 0.1; [[ ! -f /tmp/mission_control.open ]] && …` |
| `alt + cmd - tab` |  | `skhd -k "hyper - tab"; sleep 0.07; ~/bin/cliclick_focus; sketchybar…` |
| `fn + alt - tab` |  | `skhd -k "hyper - tab"; sleep 0.07; win_grid fill; sketchybar --trig…` |

## Keychron Q1 keys (`skhd/q1_specific`)

| Hotkey | Where | Action |
|---|---|---|
| `f13` |  | `keylight toggle` |
| `shift - f13` |  | `keylight boost` |
| `shift + alt - f13` |  | *blocked* |
| `f14` |  | mute / unmute |
| `shift - f14` |  | `if [[ $(yabai -m query --windows --window \| jq -r '.app') != "Total…` |
| `shift + alt - f14` |  | *blocked* |
| `0x53` |  | `sendmidi dev "IAC Driver SID" cc 1 1; sleep 3; sendmidi dev "IAC Dr…` |
| `0x54` |  | `sendmidi dev "IAC Driver SID" cc 2 1; sleep 3; sendmidi dev "IAC Dr…` |
| `shift - 0x53` |  | `/opt/homebrew/bin/sendmidi dev "IAC Driver TMX" ch 1 on 55 0` |
| `shift - 0x54` |  | `/opt/homebrew/bin/sendmidi dev "IAC Driver TMX" ch 1 on 57 0` |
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
| `ctrl - 0x2C` |  | ctrl + - : restart yabai (fn - y) when window management acts up |
| `ctrl - up` |  | `win_grid fill` — replaces "focus next control" |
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
| `ctrl + alt + cmd - e` |  | `trap 'yabai -m config mouse_follows_focus off' EXIT; yabai -m confi…` |

## ctrl layer: apps and tools (`skhd/ctrl_hotkeys`)

| Hotkey | Where | Action |
|---|---|---|
| `ctrl - backspace` |  | forward delete |
| `ctrl - 1` |  | `pgrep -fl "ChatGPT.app" >/dev/null && open_or_focus "/Applications/…` |
| `ctrl + cmd - 1` |  | `/opt/homebrew/bin/nowplaying-cli previous` |
| `ctrl - 2` |  | `open_or_focus "Claude"` — TODO: Claude's window sometimes starts hidden |
| `ctrl + cmd - 2` |  | `/opt/homebrew/bin/nowplaying-cli togglePlayPause` |
| `ctrl - 3` |  | `open_or_focus "Helium"` |
| `ctrl + cmd - 3` |  | `/opt/homebrew/bin/nowplaying-cli next` |
| `ctrl - 4` |  | `open_or_focus "texmaker"` |
| `ctrl + cmd - 4` |  | `open_or_focus "DiffChecker"` |
| `ctrl - 5` |  | `skhd -k "ctrl - p"` |
| `ctrl + cmd - 5` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 6` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 7` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl + cmd - 8` |  | *blocked* — replaces Finder's "sort by" |
| `ctrl - q` |  | `open_or_focus "Notes"` |
| `ctrl + cmd - q` |  | `quit_script` — replaces "lock screen" |
| `ctrl + alt - q` |  | *blocked* |
| `ctrl + alt + cmd - q` |  | *blocked* |
| `ctrl - w` |  | `open_or_focus "TextEdit"` |
| `ctrl + cmd - w` | in SoundID Reference | `~/bin/close_soundid; sleep 0.37; ~/bin/cliclick_focus; sleep 0.07; …` |
| `ctrl + cmd - w` | elsewhere | `skhd -k "cmd - w"; sleep 0.37; ~/bin/cliclick_focus; sleep 0.07; sk…` |
| `ctrl + alt - w` |  | `open_or_focus "Pages"` |
| `ctrl - e` |  | `open_folder /Users/q/Shelf` — replaces "end of line". TODO: odd when both displays have Finder windows |
| `ctrl + cmd - e` |  | `osascript -e 'tell application "System Events" to tell process "Fin…` |
| `ctrl + alt - e` |  | `! pgrep -x "Karabiner-Elements" > /dev/null && (open_or_focus "Kara…` |
| `ctrl - r` |  | `open_or_focus Reaper` |
| `ctrl + cmd - r` |  | `open_or_focus "DaVinci Resolve"` — replaces "swap characters" |
| `ctrl + alt - r` |  | `open_or_focus "Reminders"` |
| `ctrl + alt + cmd - r` |  | *blocked* |
| `ctrl + cmd - t` |  | `open_or_focus "texmaker"` — replaces "add to sidebar" |
| `ctrl + alt - t` |  | `osascript -e 'tell application "Finder"' -e 'activate' -e 'try' -e …` |
| `ctrl + alt + cmd - t` |  | `osascript ~/bin/focused_finder_path.applescript && skhd -k "hyper -…` |
| `ctrl - z` |  | `open_or_focus "zoom.us"` |
| `ctrl - u` |  | *blocked* |
| `ctrl - o` |  | `open_or_focus "OBS"` — replaces "new line after the cursor" |
| `ctrl - p` |  | `open_or_focus "PDFGear"` — replaces "line up" |
| `ctrl + cmd - p` |  | `open_or_focus "Passwords"` |
| `ctrl + alt - p` |  | `open_or_focus "Pixelmator Pro"` |
| `ctrl - a` |  | `open_or_focus --cold-start 1.37 foobar2000` — replaces "line start" |
| `ctrl + alt - a` |  | play / pause without leaving the space |
| `ctrl + alt + cmd - a` |  | *blocked* |
| `ctrl - s` |  | `open_or_focus "Safari"` |
| `ctrl + cmd - s` |  | `open_folder /Volumes/Screenshots` |
| `ctrl + alt - s` |  | `open_or_focus --cold-start 1 "System Settings"` |
| `ctrl + alt + cmd - s` |  | *blocked* |
| `ctrl - d` |  | `mouse_dock` — replaces "forward delete" |
| `ctrl + alt - d` |  | `pgrep -fl "DeepL.app" >/dev/null && open_or_focus ~/Applications/De…` |
| `ctrl + alt + cmd - d` |  | `open_folder ~/Downloads` |
| `ctrl - f` |  | `open_or_focus "Firefox"; sleep 0.07; open_or_focus "Firefox"` — replaces "character forward" |
| `ctrl + cmd - f` | in TV | `skhd -k "fn - f"` |
| `ctrl + cmd - f` | elsewhere | *passes through* |
| `ctrl + alt - f` |  | `open_or_focus "Freeform"` |
| `ctrl + alt + cmd - f` |  | `open_or_focus "Feedback Assistant"` |
| `ctrl - h` |  | `open_or_focus "Helium"` — replaces "backspace" |
| `ctrl - 0x29` |  | *blocked* |
| `ctrl - 0x32` |  | `~/bin/cliclick_focus` |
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
| `ctrl + alt - v` |  | `open -a "Windows App"; sleep 0.37; ~/bin/cliclick_focus` |
| `ctrl + alt + cmd - v` |  | OBS virtual camera |
| `ctrl - b` |  | `thunderbird_start` — replaces "character back" |
| `ctrl + cmd - b` |  | *blocked* |
| `ctrl + alt - b` |  | *blocked* |
| `ctrl + alt + cmd - b` |  | *blocked* |
| `ctrl - n` |  | `threema_start` — replaces "line down" |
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
| `ctrl + shift + alt - t` |  | `osascript ~/bin/focused_finder_path.applescript && skhd -k "ctrl - …` |
| `ctrl + shift - p` |  | `open_or_focus "Photos"` |
| `ctrl + shift - a` |  | restart AltTab when it misses windows (Firefox) |
| `ctrl + shift + cmd - s` |  | `FILE=$(/usr/bin/osascript -e 'tell application "Finder" to get POSI…` |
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
| `fn - 2` |  | ²  TODO: doesn't work in Spotlight |
| `fn - 3` |  | ³  TODO: doesn't work in Spotlight |
| `fn - 4` |  | *blocked* |
| `fn - 5` |  | *blocked* |
| `fn - 6` |  | *blocked* |
| `fn - 8` |  | [ |
| `fn - 9` |  | ] |
| `fn - 0x1B` |  | ß → \ |
| `fn - 0x18` |  | ´ |
| `fn - tab` |  | *blocked* |
| `fn - q` |  | @  (also replaces Quick Note, switched off in System Settings) |
| `fn - w` |  | custom_wake |
| `fn - e` |  | € |
| `fn - r` |  | used to send hyper - r, which nothing listens to (checked OBS and App Shortcuts) |
| `fn - t` |  | Strobe Tuner, centred |
| `fn - z` |  | *blocked* |
| `fn - u` |  | *blocked* |
| `fn - o` |  | *blocked* |
| `fn - 0x1E` |  | + → ~ |
| `fn - a` |  | blocked (replaces "show / hide the Dock") |
| `fn - s` |  | *blocked* |
| `fn - d` |  | show desktop (show_desktop); replaces "dictation" |
| `fn - g` |  | *blocked* |
| `fn - h` |  | blocked (replaces "show desktop") |
| `0x4C` |  | `~/bin/yabai_debug` |
| `fn - 0x32` |  | < → \| |
| `fn - y` |  | restart yabai |
| `fn + alt - y` |  | yabai: focus follows mouse with autoraise |
| `fn - x` |  | reload sketchybar |
| `fn - b` |  | `skhd -k "hyper - t"; sleep 0.37; osascript -e 'tell application "iT…` |
| `fn - m` |  | µ |
| `fn - 0x2C` |  | - : debug script |
| `fn - space` |  | plain space (space held = fn) |

## Karabiner rules (checked top to bottom, the first match wins)

1. Hyper + mouse button 2 / 3 → TotalMix fader up / down (DT770 volume)
2. F19 → keyboard backlight · fn + F19 → sleep (stops mpv first) · alt + F19 → display brightness on/off
3. Right cmd + keys → mouse (replaces Mouseless free mode): U O / I K / J L scroll, M , . click left/middle/right, N mouse to window, - ö ä # move
4. fn + return → keypad enter (skhd cannot bind fn + return)
5. ctrl + cmd + Z → focus the window under the mouse · ctrl + cmd + X → bring TRex to the front
6. Media and characters: alt + F1/F2 brightness and alt + F11/F12 volume in fine steps, alt + F10 mute, hyper + J/K/L rewind/play/forward, fn + 7 → \, ctrl + 8/9 → [ ]
7. ctrl + I/J/K/L → arrow keys
8. caps lock → ctrl when held, escape when tapped
9. keypad 3 → right shift when held, return when tapped
10. ctrl + T → iTerm2 hotkey window (hyper + T), then focus the window under the mouse
11. fn + V → hyper + V for OBS (its global hotkey never reaches it through skhd)
12. left cmd tapped alone → Mouseless overlay on/off
13. space → fn when held, space when tapped
14. hold left shift → trackball scrolls
15. tab → ctrl when held, tab when tapped
16. arrow keys disabled (use ctrl + I/J/K/L)

Simple modifications:

- `escape` → `f19`
- `grave_accent_and_tilde` → `non_us_backslash`
- `left_control` → `keyboard_fn`
- `non_us_backslash` → `grave_accent_and_tilde`

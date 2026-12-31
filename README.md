# "maqOS / macOSmax" : My Custom macOS Setup

Keyboard-driven macOS on a MacBook (built-in display + one external 27" 1440p
monitor to the left) with a Keychron Q1: Karabiner-Elements, skhd, yabai,
SketchyBar, a handful of small apps and a collection of scripts that glue it
all together.

This repo is my whole Mac: the configs, the scripts, my macOS settings and the
settings of every app that matters, so a new (or wiped) Mac becomes *my* Mac
again in a few steps ([see below](#rebuild)).

**The complete, always-current hotkey list is in [docs/hotkeys.md](docs/hotkeys.md)**
— it's generated from the config files, so it can't be outdated.

![The built-in display on 27 December 2026: SketchyBar instead of the menu bar](docs/screenshot_2026-12-27.jpeg)
*The built-in display on **27 December 2026** — the bar at the top is the whole
"menu bar". (It even dates itself: `27.12:7:52` = 27 December, day 7 of the
week, week 52. The bar is [decoded below](#sketchybar).)*

---

## Contents

- [Philosophy](#philosophy)
- [What's in this repo](#repo)
- [Rebuild a Mac](#rebuild)
- [Keeping it up to date](#updates)
- [How a key press travels](#keypress)
- [Keyboard: Keychron Q1 with QMK](#keyboard)
- [Hotkeys](#hotkeys)
- [Mouse, trackball & trackpad](#mouse)
- [System status bar (SketchyBar)](#sketchybar)
- [The toolbox: apps I use](#apps)
- [What it costs](#costs)
- [Kept in mind: tools I don't need right now](#kept-in-mind)
- [Scripts](#scripts)
- [Caveats](#caveats)
- [Thanks](#thanks)

---

<a id="philosophy"></a>
## Philosophy

- I only used Windows and Linux all my life — until April 2024. Back then I
  bought my first MacBook, and since then I am continuously working on my setup,
  which I want to share here.
- **The goal: the control I have right now, with the least tools possible.**
  Over the years this turned out to be the smallest setup that does everything
  I want, while using the tools that are the most efficient *in total*. That
  said, I DO use quite a few apps to get my setup to the state I want it to be. 😂
  It would be cool to have ONE all-in-one app, preferably just a "formula" like
  [skhd](https://github.com/asmvik/skhd) + [yabai](https://github.com/asmvik/yabai),
  with no UI but a very clean way to manage the config in dedicated dotfiles.
- This README is an overview. For all the details check the files directly —
  every script starts with a comment saying what it does and why. They get
  updated very often 😬
- Throughout: `alt = opt(ion)` and hotkeys = shortcuts.

### How I work

- **Keyboard first — mouse welcome.** I like using the trackpad, my trackball
  or a mouse, but everything is keyboard first: apps, windows, spaces,
  displays, even clicking. That's why [Mouseless](https://mouseless.click/) is
  such a big part of my setup — tap left `cmd` alone, type the letters shown on
  the target, and it's clicked. Together with Karabiner's right-`cmd` mouse
  keys (scroll, click, move — [see below](#mouse)) my hands rarely have to
  leave the keyboard.
- **Focus follows the mouse, the mouse follows the focus.** One main feature of
  the whole setup — it makes everything super fast. (yabai's autoraise +
  AltTab's "cursor follows focus")
- **The terminal is always one key away.** iTerm2's hotkey window
  (`ctrl - t`) comes up over whatever I'm doing, and I use it a lot, for all
  kinds of things — often faster than opening an app.
- **No hiding, no minimizing.** I don't use macOS' hide or minimize at all,
  which is why those hotkeys are switched off completely ([see below](#blocked)).
- **Control is my app key.** Many people praise the so-called hyper key
  (`ctrl + shift + alt + cmd`) for app launching. I use the Control key for this
  instead — it has basically no function in macOS other than in the terminal —
  while reserving the hyper key for special cases. (Another tip: check out
  [Rcmd](https://lowtechguys.com/rcmd/), which seems to be a cool solution too.)
- **The Dock** sits on the left, hides with no delay and holds nothing but
  Finder, Trash and Clock. SketchyBar replaces the stock menu bar, which is
  hidden (and quickly toggleable, so it's still there when I need it).
- **Cables.** Everywhere I can I use cable versions of my peripherals (or of
  all my devices in general), since personally the general wireless hype makes
  mostly no sense to me: batteries die, are bad for the environment and the
  performance is always worse than with their cable counterparts. As long as
  all cables are well managed I am happy. Honestly... I like the look of
  well-organized cables more than no cables.
- **3's and 7's.** The waits and values in the scripts (`sleep 0.37`, `0.73`,
  `1.37`, the time shown for `3.7` s, a keyboard backlight of 37 %, …) are
  chosen by feel, not measured minimums. I just love 3's and 7's. A personal
  touch.

### Why these tools

- **Scripts over apps.** I used to use [Keysmith](https://www.keysmith.app/)
  quite a bit for quick debugging and testing, since it's super convenient, but
  in the end I can implement everything I came across via bash or osascript
  (AppleScript) using jq, cliclick and all these awesome Homebrew formulae.
  Most of the time it's even faster this way. And where there was no tool for
  what I wanted, I built one: [mkff](#own-apps), [DragScroll](#own-apps),
  [DeskLight](#own-apps) and a few tiny Swift helpers.
- **Why skhd *and* Karabiner?** Karabiner can technically do everything skhd
  does. But skhd is SO nice to handle and so easy: quickly adding a thing takes
  one line, and the config files are just beautiful — separate files, building
  up "my thing" piece by piece. skhd and yabai are a nice team from the same
  developer, written in C, small and efficient. So Karabiner does what only it
  can (changing what a key *is*: caps lock → ctrl/esc, the ctrl key → fn, …) and skhd
  does the rest (what a key combination *does*).
- **Floating windows, no tiling.** I don't use yabai's tiling, just its
  floating window management plus a grid (halves, quarters, full screen) on
  hotkeys.
  > Why don't you use the newly available inbuilt window management features of macOS then?

  Because they are, like the switching of spaces (virtual desktops), way too
  slow for me because of their animations which cannot be disabled completely.
  Warning: to use yabai to its fullest one has to partially disable SIP (e.g.
  for fast space switching).
- **Homebrew for everything.** Whatever can be installed via
  [Homebrew](https://brew.sh/) is: formulae, casks, even App Store apps (via
  `mas`). All of it is listed in the `Brewfile`, so one `brew bundle` brings it
  all back.
- **No launcher.** I don't use [Raycast](https://www.raycast.com/),
  [Alfred](https://www.alfredapp.com/) or similar, since the inbuilt macOS
  features like Spotlight and the Emoji Picker are good enough for me.
  First tip: Spotlight with DuckDuckGo as your default search engine lets you
  write e.g. "yt! Queens of the Stone Age Paper Machete" and `cmd - b` opens
  your default browser with the results on YouTube. There are many such
  "bangs" for DuckDuckGo.
  Second tip: the Emoji Picker is faster with the stock hotkey
  `ctrl + cmd - space` (or any other custom hotkey) than with macOS'
  "**Press 🌐 key to**" function. My guess is that the system needs time to
  check if you are holding or pressing Globe/fn, hence the slight delay so many
  are annoyed by.
- **Why macOS and not Linux?** Honestly, my setup is basically a hand-built
  Linux tiling desktop on top of macOS. On Linux (Hyprland, niri or sway +
  Waybar + keyd) most of the glue would simply disappear: no SIP, no patching
  after updates, no clicking at positions. But Asahi Linux doesn't support my
  M4 Pro, and my audio chain (TotalMix FX, SoundID Reference) has no Linux
  version. So macOS stays for now. The day an update permanently breaks
  yabai's scripting addition, or I'm on hardware that isn't an M3/M4 Mac, I'll
  test Linux on a separate machine, starting with the audio.
- **I tested a lot more than what's in here.** Over the years I tried, read
  and watched about way more apps and tools than this README lists. What's in
  here is what survived. The rest doesn't really matter for this setup, and if
  something comes around again sometime, I'll remember.
- **Everything is rebuildable.** Dotfiles, app settings (`app_settings`) and
  `install.sh`: a new Mac is a few scripts plus some permissions away from
  this exact setup ([see below](#rebuild)).
- **Efficiency matters.** Small tools written in C (skhd, yabai, SketchyBar),
  and a bar that only redraws what changed — that cut its CPU use per window
  event by about 88 %.
- **Tested like software.** Lint and a small test kit run before every commit
  and again on GitHub for every push.

---

<a id="repo"></a>
## What's in this repo

This repo *is* `~/.config`. Files that apps expect elsewhere are symlinked from
here by `install.sh`, so editing either path edits the repo.

| Path | What |
|---|---|
| `skhd/` | hotkeys ([skhd](https://github.com/asmvik/skhd)); `skhdrc` loads the other files |
| `karabiner/karabiner.json` | key remapping ([Karabiner-Elements](https://karabiner-elements.pqrs.org/)) |
| `yabai/yabairc` | window manager ([yabai](https://github.com/asmvik/yabai)) |
| `sketchybar/` | status bar: `sketchybarrc`, `items/`, `plugins/` |
| `bin_scripts/` | the scripts behind the hotkeys, linked into `~/bin` ([overview](#scripts)) |
| `lib/common.sh` | shared settings and helpers for all scripts (display ID, the 19 px menu-bar offset, Key Light address, colours, …) |
| `macos/` | my macOS settings: `defaults.sh` (170 commented settings) and `symbolichotkeys.plist` (keyboard shortcuts) |
| `app_settings/` | the settings of my vital apps, filtered: no licences, IDs or window positions (`app_settings list` shows what's in and what's left out) |
| `zsh_configs/` | `.zshrc`, `.zprofile`, `.pydoro.ini` |
| `launchagents/` | login items: `custom_start`, `display_watcher` (runs `custom_wake` when the Babyface Pro is attached/detached, and `on_display_change` — reloads SketchyBar and restarts AltTab — on display-only switches), `traffic_guard` (deactivates yellow traffic lights with a `"deactivated"` pill and toggles the green button's dropdown menu on click) and the TotalMix feedback listener |
| `linearmouse/`, `btop/`, `ghostty/`, `mouseless_gh-backup/` | app configs that are plain files |
| `qmk/` | my Keychron Q1 firmware: `keymap.c` + the compiled `.hex` ([qmk/README.md](qmk/README.md)) |
| `tools/` | sources: [DragScroll](tools/DragScroll), `capslock_off`, `display_watcher`, `mouse_guard`, `DeskLight`, `ai_panel`, `traffic_guard`, `hotkeys_doc.py` (generates `docs/hotkeys.md`) |
| `tests/` | old-vs-new test kit for scripts and hotkeys, plus static checks that also run on GitHub ([tests/README.md](tests/README.md)) |
| `CLAUDE.md` (= `GEMINI.md`) | rules for the AI agents working on this repo |
| `docs/` | [hotkeys.md](docs/hotkeys.md), [macos_shortcuts.md](docs/macos_shortcuts.md) (complete stock macOS shortcuts inventory), [sudoers.md](docs/sudoers.md), [chatgpt_profiles.md](docs/chatgpt_profiles.md), [ideas.md](docs/ideas.md) (later work) |
| `Brewfile` | everything installed via Homebrew and the App Store |
| `githooks/`, `.gitleaks.toml` | the secret scan that runs before every commit |

---

<a id="rebuild"></a>
## Rebuild a Mac

From a fresh macOS to my setup. Each step is safe to run again.

```bash
# 1. the repo becomes ~/.config
git clone https://github.com/qns7/macOS.qotfiles.git ~/.config

# 2. links, launch agents, git hook (changes no settings)
~/.config/install.sh

# 3. apps and tools
brew bundle --file=~/.config/Brewfile

# 4. macOS settings: compare first, then apply (asks y/N)
~/.config/macos/defaults.sh --check
~/.config/macos/defaults.sh --apply

# 5. app settings: open each app once, quit it, then
app_settings restore all
```

Then the parts that can't (or shouldn't) be scripted:

- **Permissions**: Accessibility / Input Monitoring for skhd, yabai,
  Karabiner, AltTab, LinearMouse, Mouseless, MiddleClick, Menuwhere,
  DragScroll, display_watcher, traffic_guard, mkff, Handy, …
- **yabai's scripting addition**: partially disable SIP and add the sudo rules
  from [docs/sudoers.md](docs/sudoers.md). After macOS updates, `razpatch` if
  the scripting addition stops loading.
- **My own apps**: [mkff](https://github.com/qns7/mkff/releases/latest)
  (release download) and DragScroll (`install.sh` builds it from
  [tools/DragScroll](tools/DragScroll) with the Command Line Tools).
  Both as login items.
- **[brightness](https://github.com/nriley/brightness)**, built from source
  into `/usr/local/bin` ([why](#caveats)).
- **The Screenshots volume** (`/Volumes/Screenshots`): screenshots and the
  bar's `S` disk value expect it.
- **Licences** (Shottr, BetterDisplay Pro, …) — they never go into the repo.
- **Private, machine-specific settings** (e.g. the weather location) go into
  `~/.zshrc.local`, which is never committed.
- **Left out of `app_settings` on purpose**: SoundID Reference (calibration via
  the Sonarworks account), foobar2000 (back up `~/Library/foobar2000-v2` by
  hand), Logi Tune and Elgato Control Center (nothing worth keeping in their
  preferences).
- **The keyboard**: the Q1 keeps its firmware; to flash it again see
  [qmk/README.md](qmk/README.md).
- **Audio drivers and licences**: RME's driver (with the *Fireface USB
  Settings* app) for the Babyface Pro, and iLok License Manager for plug-in
  licences.
- **TotalMix FX**: its mixer state belongs to one Babyface (serial number in
  the file name and inside the files). Start TotalMix once with the interface
  connected *before* `app_settings restore`, or that file is skipped. On a
  different Babyface, restore swaps the old serial for the new one and says
  so — tested with fake files only, not with a second unit: check the mixer
  afterwards.
- **Command Line Tools** (`xcode-select --install`): `install.sh` builds
  DragScroll, DeskLight and the Swift helpers (`capslock_off`,
  `display_watcher`, `mouse_guard`, `ai_panel`, `traffic_guard`) with them — no Xcode needed.
- **Apple Shortcuts**: a few small helpers (e.g. `new.txt` / `new.docx` /
  `new.xlsx` to create files, the `sTrash` / `mTrash` / `Trashes` droplets) —
  they come back via iCloud if Shortcuts sync is on, not via this repo.
- **Safari web apps** (GEMINI, rain.today) and `mountPhilibrary`, my own
  AppleScript app that mounts a network drive — not in the repo, because it
  contains the drive's address.

---

<a id="updates"></a>
## Keeping it up to date

**`ug`** (or `ug -n` for a dry run) saves the current state and pushes it:

1. refreshes the copies of files that live outside the repo (Mouseless config,
   launch agents)
2. `brew bundle dump` → `Brewfile`
3. `app_settings snapshot` → `app_settings/`, and the keyboard shortcuts →
   `macos/symbolichotkeys.plist`
4. notes when a setting changed in System Settings that `macos/defaults.sh`
   doesn't know yet (`macos/defaults.sh --check` shows which)
5. regenerates `docs/hotkeys.md`
6. commits ("date · areas that changed") and pushes

A pre-commit hook ([gitleaks](https://github.com/gitleaks/gitleaks), rules in
`.gitleaks.toml`) blocks commits that contain secrets, passwords, MAC
addresses or GPS coordinates.

**Testing a change**: `tests/run.sh` runs a script old (last commit) vs. new
against fake commands — nothing moves on screen, nothing gets launched — and
shows exactly what changed. `tests/run.sh --skhd` does the same for every
hotkey, `--shell` for the shell config, `--suite` for all of it
([tests/README.md](tests/README.md)).

---

<a id="keypress"></a>
## How a key press travels

```
keyboard (MacBook or Q1/QMK)  →  Karabiner-Elements  →  skhd  →  script / app
                                                                  ↘ yabai, SketchyBar
```

Karabiner changes keys first:

| Key | Becomes |
|---|---|
| **caps lock** | ctrl when held, esc when tapped |
| the physical **ctrl** key | fn |
| **esc** | F19 |
| ctrl + **I J K L** | arrow keys |

Five more rules are in `karabiner.json` but switched off: tab → ctrl and
space → fn when held, left `shift` held → trackball scrolls, arrow keys off,
and left `cmd` tapped → Mouseless (a workaround from before Mouseless fixed
it — Mouseless now opens its overlay on a left `cmd` tap itself).
[docs/hotkeys.md](docs/hotkeys.md) lists which rules are active.

skhd then turns key combinations into commands. So in this README, `ctrl`
means caps lock held, and `fn` the physical fn or ctrl key (on the Q1: its
layer key, [see below](#keyboard)).
With `.blacklist` in `skhdrc` (Ghostty, iTerm2, Maccy, Terminal, Windows App)
I keep a normal Control key where I need it.

---

<a id="keyboard"></a>
## Keyboard: Keychron Q1 with QMK

Since 2022 I have used a Keychron Q1 (V1, ISO German) as my external keyboard
beside my laptop when I'm at home. Before that I went through several Logitech
K100s over the years and got tired of them breaking. So I went for a nice
mechanical one I got in a sweet deal — one I can easily repair myself IF
something happens (nothing has, so far). And after extensive modding it sounds
and looks SO good, which is a nice side-benefit 🙃

Its QMK keymap mimics the built-in keyboard as
closely as possible. The source (`qmk/keymap.c`) and the compiled firmware are
in [qmk/](qmk/README.md) — the last source was lost, so it was rebuilt from the
firmware, key for key.

```
ESC               F1       F2       F3       F4       F5       F6       F7       F8       F9       F10      F11      F12      F13      F14
NUBS ^   1        2        3        4        5        6        7        8        9        0        MINS ß   EQL ´    BSPC              P1
TAB      Q        W        E        R        T        Y z      U        I        O        P        LBRC ü   RBRC +                     P2
CAPS     A        S        D        F        G        H        J        K        L        SCLN ö   QUOT ä   NUHS #   ENT               P3
LSFT     GRV <    Z y      X        C        V        B        N        M        COMM ,   DOT .    SLSH -            RSFT     UP
MO(FN)   LOPT     LCMD                                         SPC                        RCMD     ROPT     MO(FN)   LEFT     DOWN     RGHT
--------------------------------------------------------------FN-LAYER-------------------------------------------------------------------------
C(____)           BRID     BRIU     F15      F16      F17      F18      MRWD     MPLY     MFFD     MUTE     VOLD     VOLU     S(____)  S(____)
C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  DEL               S(____)
C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)                    S(____)
C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)           S(____)
____     C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)  C(____)           ----     PGUP
____     ____     ____                                         C(____)                    ____     ____     ____     HOME     PGDN     END
```

`C(____)` = ctrl + that key, `S(____)` = shift + that key, `____` = unchanged.

QMK can't send Apple's fn (Globe) key, so the fn layer sends ctrl + key
instead — and Karabiner's "ctrl → fn" (a simple modification for *every*
keyboard) turns that into fn + key. On the built-in keyboard the same rule
makes both keys left of opt (fn and ctrl) fn keys. So the Q1's `MO(FN)` key
works like the MacBook's fn key, and the bottom-left row matches the built-in
one as closely as three keys can: fn · opt · cmd (the built-in has
fn · ctrl · opt · cmd; ctrl lives on caps lock on both).

The extra keys (`skhd/q1_specific`):

| Key | Action |
|---|---|
| `F13` / `shift - F13` | Elgato Key Light on/off / full brightness and back (`keylight`) |
| `F14` / `shift - F14` | mute ([SwitchAudioSource](https://github.com/deweller/switchaudio-osx)) / show or send RME TotalMix FX behind other windows |
| `P1` / `P2` | MIDI to [Sonarworks SoundID Reference](https://www.sonarworks.com/soundid-reference) ([SendMIDI](https://github.com/gbevin/SendMIDI)): `FINAL` (speakers) / `Beyerdynamic` (headphones) + max output slider |
| `shift - P1` / `shift - P2` | MIDI to TotalMix FX: Snapshot 2 (`STANDARD`) / Snapshot 4 (`ALL_ANLB`, via `tmx_all_anlb`: JBL reminder pill, SoundID headphones + 4 s silent 48 V warm-up via `48V_MUTE`, then unmute) |
| `P3` | right shift when held, return when tapped (Karabiner) — one-handed Shift & Return right next to the trackball/mouse |
| `F15`–`F18` (fn layer) | Mission Control, Spotlight, Dictation, Do Not Disturb |

Why `P3` is shift when held and return when tapped: it sits at the far-right
edge right beside the trackball/mouse, so holding it with the right hand gives
instant access to the `shift` secondary layer of `F13`, `F14`, `P1` and `P2`
— as well as Shift+scroll (horizontal scrolling) and Shift+click/drag (range
selection, constraining aspect ratio/axes) while working with the pointer —
and tapping it confirms dialogs with Return without moving back to the home row
(`fn + P3` sends `S(KC_P3)` → `shift + return`).

The option "Use F1, F2, etc. keys as standard function keys" can be toggled
with a SketchyBar item ([see below](#fn-item)). It only affects the built-in
keyboard, which honestly is a feature and not a bug in my case.

---

<a id="hotkeys"></a>
## Hotkeys

My goal is a few modifiers (or modifier pairs) which, together with the
available "action keys", control my whole system in a layer-like setup:
`Control`, `Option + Command`, `Option`, `Command` and `Globe/fn`.
That's in theory not at all different from the goal of basically every
keyboard layout, I agree, but building my own system "from the ground up"
seemed logical to me: I choose placements, priorities and modifier layering
myself, which makes it very easy to experiment, maintain and bugfix quickly.
Another benefit: one basically doesn't have to achingly remember hotkeys,
because choosing and setting them up does half the job for you imho.

<a id="blocked"></a>
Many stock macOS hotkeys are either switched off in
`System Settings > Keyboard > Keyboard Shortcuts…` (97 of 109 — saved in
`macos/symbolichotkeys.plist`), swallowed at the DriverKit layer in Karabiner
(`hyper - . / , / w` for macOS's hidden `sysdiagnose`, `stackshot`, and Wi-Fi
diagnostics), or, where macOS doesn't let you change them, overwritten in skhd
with a new function or with `return` (`skhd/deactivation_of_stock_hotkeys`),
e.g. `alt + cmd - h : return   # hide others`.
The complete inventory of every stock macOS shortcut layer (including hidden
`sysdiagnose` / `stackshot` chords, Globe/`fn` keys, text-field Emacs bindings,
and Finder) is in [docs/macos_shortcuts.md](docs/macos_shortcuts.md).

Below is a selection to give an idea of the "system"; **everything** is in
[docs/hotkeys.md](docs/hotkeys.md).

### Window management

| Hotkey | Laptop keyboard | Action |
|---|---|---|
| `ctrl - up` | `fn - i` | fill the screen |
| `ctrl - down` | `fn - k` | built-in screen size (1800 × 1131), centred |
| `ctrl - left` / `right` | `fn - j` / `l` | left / right half |
| `ctrl + cmd - up` / `down` | `fn + cmd - i` / `k` | top / bottom half |
| `ctrl - ü` `+` `ä` `#` | `fn - p` `ü` `ö` `ä` | quarters |
| `ctrl + alt - down` | `fn + alt - k` | centre |
| `ctrl + cmd - left` / `right` | `fn + cmd - j` / `l` | to the previous / next display, maximised |

All grid layouts go through one script, `win_grid <layout>` (`fill`, `left`,
`top-right`, …), which also moves the mouse onto the window.

### Spaces and displays

| Hotkey | Action |
|---|---|
| `alt + cmd - ^` | **App Exposé** |
| `alt + cmd - 1` / `2` | previous / next space on the current display (removes empty spaces on the way; with `ctrl` it doesn't) |
| `alt + cmd - 3` | **Mission Control** |
| `alt + cmd - w` | new space on the current display |
| `ctrl + alt + cmd - w` | move the whole app in front to a new space |
| `alt + cmd - e` | jump to the other display |
| `ctrl + alt + cmd - e` | move the current space (and all its windows) to the other display |
| `alt + cmd - d` | next native-fullscreen space, or remove all empty spaces if there is none |
| `ctrl - -` / `fn - y` | restart yabai |

### Window (and app) switching

| Hotkey | Action |
|---|---|
| `alt + cmd - tab` | **move focus to the next window** (`fn + alt - tab` also maximises it) |
| `cmd - tab` | [AltTab](https://github.com/lwouis/alt-tab-macos): all apps, **visible spaces, this screen**, recently focused first |
| `alt - tab` | AltTab: all apps, **all spaces, all screens**, alphabetical |
| (in AltTab) `^` / `q` / `w` / `esc` | go up the list / quit the app / close the window / cancel |

### Apps: the ctrl layer

`ctrl` + key opens or focuses an app (`open_or_focus`); with `cmd`, `alt` or
`alt + cmd` the same key opens related apps, and with `shift` it runs small
helpers.

| Key | `ctrl` | `ctrl + cmd` | `ctrl + alt` | `ctrl + alt + cmd` | `ctrl + shift` |
|---|---|---|---|---|---|
| 1 2 3 | [ChatGPT](https://chatgpt.com/) · [Claude](https://claude.com/download) · [Antigravity](https://antigravity.google/) | previous · play/pause · next track | | | |
| 4 5 | [PDFGear](https://apps.apple.com/app/id6469021132) · [texmaker](https://www.xm1math.net/texmaker/) | [DiffChecker](https://www.diffchecker.com/) | | | |
| Q | **Notes** | **quit the app in front** (`quit_script`; all ChatGPT instances) | quit front ChatGPT instance only (`ChatGPT`) | | **Quick Note** |
| W | **TextEdit** | close the window | **Pages** | move app to a new space | wake-up routine (`custom_wake`) |
| E | **Finder** at ~/Shelf | Finder to the front | [Karabiner-Elements](https://karabiner-elements.pqrs.org/) | | |
| R | [Reaper](https://www.reaper.fm/) | [DaVinci Resolve](https://www.blackmagicdesign.com/products/davinciresolve) | **Reminders** | | radio |
| T | Terminal ([iTerm2](https://iterm2.com/) hotkey window) | texmaker | Trash in a new window | Terminal in the front Finder folder | paste date / time |
| Z | [Zoom](https://www.zoom.us/) | | | | |
| O | [OBS](https://obsproject.com/) | | | | |
| P | PDFGear | **Passwords** | [Pixelmator Pro](https://apps.apple.com/app/id6746662575) | | **Photos** |
| A | [foobar2000](https://www.foobar2000.org/mac) | | | | restart AltTab |
| S | **Safari** | Finder at Screenshots | **System Settings** | | **Type to Siri** |
| D | show the Dock (`mouse_dock`) | | [DeepL](https://www.deepl.com/) | Finder at Downloads | |
| F | [Firefox](https://www.mozilla.org/firefox/) | **native fullscreen** | **Freeform** | **Feedback Assistant** | |
| H | Helium | | | | |
| < | mouse to the focused window | **Screenshot Options** | | | |
| Y | [Shottr](https://shottr.cc/) fullscreen screenshot | focus the window under the mouse | | [Ipe](https://ipe.otfried.org/) | download the browser tab's video (yt-dlp) |
| X | Shottr area screenshot | [TRex](https://github.com/amebalabs/TRex) to the front | | texmaker | |
| C | Shottr | show the time for 3.7 s | TRex OCR | **Calculator** | |
| V | [VS Code](https://code.visualstudio.com/) | [IINA](https://iina.io/) | [Windows App](https://apps.apple.com/app/id1295203466) | OBS virtual camera | paste the clipboard URL shortened |
| B | [Thunderbird](https://www.thunderbird.net/) | | | | background rain sounds |
| N | [Threema](https://threema.ch/) | [WhatsApp](https://www.whatsapp.com/) | | | |
| M | **FaceTime** | | | | restart Mouseless |
| space | | **Character Viewer** | **Spotlight** | | |
| return | | | | | menu bar on/off |

**App-specific keys** (in `skhdrc`, only while that app is in front):

| App | `cmd - d` | `cmd - s` | `cmd - f` | other |
|---|---|---|---|---|
| [ChatGPT](https://chatgpt.com/) | | | | `ctrl + shift + cmd - s` cycle account profile (1 → 2 → 3) · `ctrl + shift + alt - s` toggle concurrent / single mode · `ctrl + shift + cmd - h` local session handover to next non-limited account ([docs](docs/chatgpt_profiles.md)) · `ctrl + alt - q` quit front instance only |
| **Finder** | | | | `ctrl + shift + cmd - s` open selected file in Shottr |
| [DeepL](https://www.deepl.com/) | delete the translated text | switch the languages | | |
| [foobar2000](https://www.foobar2000.org/mac) | focus the library | | focus the search bar | |

### The fn layer and Karabiner keys

| Hotkey | Action |
|---|---|
| `fn - 2` `3` `8` `9` `ß` `q` `e` `+` `<` `m` | ² ³ [ ] \ @ € ~ \| µ ([table below](#characters)) |
| `fn - d` | show desktop |
| `fn - w` | wake-up routine (`custom_wake`) |
| `fn - y` / `fn - x` | restart yabai / reload SketchyBar |
| `fn - b` | set the Key Light brightness |
| `fn - t` | [StroboTuner](https://www.katsurashareware.com/strobetuner/) |
| `fn - f*` | **F\* / special function** |
| `fn - left / up / down / right` | **Home / Page Up / Page Down / End** |
| `fn - return` | debug script (`yabai_debug`) |
| `esc` (= F19) / `fn - esc` / `alt - esc` | keyboard backlight / sleep now / built-in display on/off |
| `alt - f1` / `f2`, `alt - f11` / `f12` | **brightness / volume** in fine steps |
| `alt - f10` | **mute** |
| hyper + `J` `K` `L` | rewind · play/pause · fast-forward |
| `alt - delete` / `cmd - delete` | delete the word / the rest of the line to the right |
| `space` (Finder) | "pimped" Quick Look ([Folder Preview](https://apps.apple.com/de/app/folder-preview/id6698876601?l=en-GB&mt=12)) |

<a id="characters"></a>
Special characters on the German layout — the stock key and my shortcut:

| Character | Stock (German layout) | My shortcut |
|---|---|---|
| ² ³ | — | `fn - 2` / `fn - 3` |
| [ ] | `alt - 5` / `alt - 6` | `fn - 8` / `fn - 9`, `ctrl - 8` / `ctrl - 9` (Karabiner) |
| { } | `alt - 8` / `alt - 9` | — |
| \ | `shift + alt - 7` | `fn - ß`, `fn - 7` (Karabiner) |
| \| | `alt - 7` | `fn - <` |
| ~ | `alt - n` | `fn - +` |
| @ | `alt - l` | `fn - q` |
| € | `alt - e` | `fn - e` |
| µ | `alt - m` | `fn - m` |

---

<a id="mouse"></a>
## Mouse, trackball & trackpad

Every mouse with the widely available "5 buttons layout" works. I used
variants of the Microsoft IntelliMouse Explorer 3.0 for decades (the 2017
Classic IntelliMouse was a letdown, the 2019 Pro IntelliMouse perfect again),
and today I love a Kensington Expert trackball; the settings live in
[LinearMouse](https://linearmouse.app/) (`linearmouse/linearmouse.json`, one
scheme per device).

| Action | What it does |
|---|---|
| `ctrl` + left button (drag) / right button (drag) | move / resize the window (yabai) |
| hold `ctrl + cmd` and move the mouse | **scroll** without touching the wheel — the pointer stays put ([DragScroll](#own-apps)); with `shift`: horizontally |
| right `cmd` + `U O` / `I K` / `J L` | scroll (Karabiner, replaces Mouseless' free mode) |
| right `cmd` + `M` `,` `.` | left / middle / right click |
| right `cmd` + `N` | mouse to the focused window |
| right `cmd` + `-` `ö` `ä` `#` | move the mouse (hold left `alt` for 3.7× fast, left `shift` for 0.37× slow) |
| left `cmd` tapped alone | [Mouseless](https://mouseless.click/) overlay: click anything by typing |
| scroll-wheel button / three fingers | middle click: open/close tabs, paste in the terminal, … ([MiddleClick](https://github.com/artginzburg/MiddleClick)) |
| `cmd` + right button | the app's menu at the pointer ([Menuwhere](https://manytricks.com/menuwhere/)) |
| forward / back buttons | universal forward / back |
| `alt + cmd` + left / right button | tab to the left / right |
| `alt` (+ `shift`) + scrolling | faster (horizontal) scrolling |
| hyper + mouse buttons 2 / 3 | headphone volume (TotalMix FX fader, Karabiner) |
| `shift` + top-left button (Kensington Expert) | show or send TotalMix FX behind other windows (same as `shift - F14`, Karabiner) |
| three fingers up / down (trackpad) | **Mission Control** / **App Exposé** |

The right-`cmd` mouse keys (scrolling, clicking, moving the pointer) are things
Mouseless can do too. There I still run into a few small inconveniences and
bugs, so for now Karabiner handles them — until they're perfect in Mouseless,
which they will be ♥️

---

<a id="sketchybar"></a>
## System status bar ([SketchyBar](https://github.com/FelixKratz/SketchyBar))

SketchyBar replaces the stock menu bar and shows the system information I want
to see up there, plus some clickable features I like. The stock menu bar is
hidden (yabai makes it invisible) and quickly toggleable. The bar is only on
the built-in screen — the external screen has no permanent bar at all — and
you gain a few pixels under the notch.

![SketchyBar on the built-in display, 27 December 2026](docs/bar_2026-12-27.png)

The text is **not vertically centred** on purpose (`y_offset=7`): on the
Mini-LED display with the bar's background black, this looks more balanced
to me in real life, because the bezels — like the notch — disappear, so the
screen appears larger and the bezels smaller too.

The bar is **event-driven**: a window or space change redraws only the space
item, an app launch or quit only the app items (`space_refresh` /
`apps_changed`, triggered by yabai and the hotkeys). That cut the bar's CPU
use per window event by about 88 %.

Items from left to right — e.g. the bar picture above reads
`4.1:K.6:Shottr` · `KC:FN _ 24S.56R:67I.37E.11S:80C :shutdwn: :restart:` (those
two are hidden by the notch) ·
`AI:SoundIDReference` · `C:1:2:3:G _ ✉ _ CAM:ELG:REM:CFW _ 27.12:7:52` (plus
macOS's purple screen-capture dot on the right edge).

**Left side**

- **_Monitor / MacBook_**: external or built-in display focused (dimmed if
  there are empty spaces, orange if there are fullscreen spaces)
  [click: restart yabai, Mouseless and Karabiner (`restart_helpers`)]
- **Numbers**: spaces on the current display . current space : windows on the
  current space . apps on the current space (above 9 as letters: A = 10, …) —
  `4.1:K.6` = 4 spaces, on space 1, 20 windows (`K`), 6 apps
- **Text**: the app in front (orange: iTerm2)

**Left of the notch**

- **KC**: [KeyboardCleanTool](https://folivora.ai/keyboardcleantool/) cleaning
  mode [click: on/off]
- <a id="fn-item"></a>**FN / SF**: "Use F1, F2, etc. keys as standard function
  keys" [click: toggle]
- **Memory**: swap in tenths of a GB `S` . used memory in percent `R`,
  coloured by memory pressure [click: Activity Monitor] — `24S.56R`
- **Disks**: used percent of the internal disk `I` . the external disk `E` .
  the Screenshots volume `S` [click: Disk Utility] — `67I.37E.11S`
- **Battery**: percent, `C` charging / `B` on battery, `FF` = 100 % — `80C`
- **The notch: two hidden buttons.** `:shutdwn:` and `:restart:` sit exactly
  behind the notch, so you never see them — the notch itself becomes two
  buttons: its left half shuts down, its right half restarts [click: opens
  macOS' own shut down / restart dialog]

**Right of the notch**

- **Audio**: volume, `AI` for the audio interface, `XX` muted, `FF` 100 % :
  output device [click: SoundID Reference]

**Right side**

- **C:1:2:3:G**: AI agents — Claude, Codex primary / secondary / tertiary, Gemini
  Antigravity (blue working, cyan/teal background shell command or subagent
  running, yellow waiting on you, orange / dark-orange / red for `≤ 10 %` /
  `≤ 5 %` / `0 %` remaining, underlined when weekly, Bold when open with an
  active sub, Regular when closed or free) [click or `ctrl + shift + cmd - a`:
  dropdown with `5h` / `7d` remaining quotas, reset times, live burn rates,
  collapsible project & agent cache storage, clickable rows, and `Refresh`
  (`ai_usage` + floating `ai_panel`, always anchored under `C:1:2:3:G` on the
  built-in display even when triggered from an external screen)]
- **_Envelope_ / XX**: new mail / [Thunderbird](https://www.thunderbird.net/)
  not running [click: open Thunderbird]
- **CAM**: [Logi Tune](https://www.logitech.com/en-us/video-collaboration/software/logi-tune-software.html) [click: open / focus]
- **ELG**: DeskLight control panel (`tools/DeskLight`, talks to the Key Light REST API) [click: open/quit]
- **REM**: [Remote for Mac](https://cherpake.com/apps/remote-mouse-keyboard/) [click: start/quit]
- **CFW**: [Cloudflare WARP](https://formulae.brew.sh/cask/cloudflare-warp) [click: connect/disconnect]
- *(**VPN** / Viscosity item commented out in `sketchybarrc` to make room for `C:1:2:3:G`)*
- **Numbers**: date (DD.MM) [click: show the time] : day of the week : week of
  the year (orange while the menu bar is shown) [click: menu bar on/off] —
  `27.12:7:52` (with a tiny right-edge spacer so macOS's privacy indicator dot
  sits cleanly beside it)

---

<a id="apps"></a>
## The toolbox: apps I use

<a id="own-apps"></a>
**My own apps** — built because there was no alternative out there:

| App | What for |
|---|---|
| [**mkff**](https://github.com/qns7/mkff) | Media Key Forwarder for foobar2000: the media keys *always* go to foobar2000 — even when Safari or a browser is playing — and do nothing when it isn't running (no accidental Apple Music). |
| [**DragScroll**](tools/DragScroll) | hold `ctrl + cmd` and move the mouse to scroll (with `shift`: sideways), the pointer stays where it is. My rewrite of [emreyolcu/drag-scroll](https://github.com/emreyolcu/drag-scroll). |
| [**DeskLight**](tools/DeskLight) | native macOS control panel for the Elgato Key Light (`ELG` in the bar): opens centred on the built-in display with the 19 px notch offset, talks directly to the Key Light REST API with Bonjour fallback, needs no Accessibility or Automation permissions. |
| `capslock_off` | tiny Swift tool that switches caps lock off (`tools/capslock_off`). Wiping the keyboard in cleaning mode (KC in the bar) presses caps lock too, and macOS still toggles it even though KeyboardCleanTool blocks the keys — so leaving cleaning mode runs this first. There's no simple built-in command for it. |
| `display_watcher` | tiny Swift listener (`tools/display_watcher`, run as a launch agent) that runs `custom_wake` on Babyface Pro USB attach/detach, runs `on_display_change` (reloads SketchyBar + restarts AltTab) on display-only switches, and renders the dimmed status HUD pills. |
| `mouse_guard` | fast (~3–6 ms) Swift CLI (`tools/mouse_guard`) that moves or nudges (`nudge`) the cursor without freezing input, centres directly over yabai's Unix socket (`center`, used by `rcmd - n` / `ctrl - <`), suppresses automatic centring / delayed focus pulls when you move the mouse, hold a button, or press a new key, and sends edge-delta pushes (`push`, aborting early if you move the pointer or click) for Dock and hidden menu bar reveals. |
| `ai_panel` | tiny non-activating Swift `NSPanel` (`tools/ai_panel`) that renders the `C:1:2:3:G` dropdown directly beneath the bar on the built-in display, even when triggered via `ctrl + shift + cmd - a` while focus and pointer are on an external monitor (SketchyBar only draws popups on the active display). |
| `traffic_guard` | tiny Swift `CGEventTap` + Accessibility launch agent (`tools/traffic_guard`) that overrides every window's yellow and green traffic lights: clicking yellow swallows minimise and flashes a tiny `"deactivated"` pill, clicking green swallows native fullscreen / zoom and toggles macOS's green-button dropdown menu on click (opens via `AXShowMenu`, dismisses on a second click when `ThemeWidgetControlViewService` is on screen, falling back to `"deactivated"` if unavailable), while leaving the red close button untouched. |

**The core** — what the setup is built on:

| App | What for |
|---|---|
| [Karabiner-Elements](https://karabiner-elements.pqrs.org/) | changes what keys *are* |
| [skhd](https://github.com/asmvik/skhd) | changes what key combinations *do* |
| [yabai](https://github.com/asmvik/yabai) | windows, spaces and displays management — floating, with a grid |
| [SketchyBar](https://github.com/FelixKratz/SketchyBar) | the status bar |
| [AltTab](https://github.com/lwouis/alt-tab-macos) | window switching with a lot of nice features like cursor follows focus — I mostly use list views (settings in `app_settings/`) |
| [LinearMouse](https://linearmouse.app/) | per-device mouse/trackball settings and button mappings |
| [Mouseless](https://mouseless.click/) | click anything with the keyboard |
| [MiddleClick](https://github.com/artginzburg/MiddleClick) | middle click with three fingers |
| [Menuwhere](https://manytricks.com/menuwhere/) | an app's menus at the pointer |
| [cliclick](https://github.com/BlueM/cliclick), [jq](https://jqlang.github.io/jq/), [SwitchAudioSource](https://github.com/deweller/switchaudio-osx), [SendMIDI](https://github.com/gbevin/SendMIDI), [nowplaying-cli](https://github.com/kirtan-shah/nowplaying-cli), [mac-brightnessctl](https://github.com/rakalex/mac-brightnessctl) | the small formulae the scripts use |

**Everyday tools:**

| App | What for |
|---|---|
| [iTerm2](https://iterm2.com/) | my main terminal (hotkey window on `ctrl - t`) |
| [Ghostty](https://ghostty.org/) | testing it further — I may switch completely later (config in `ghostty/`) |
| [Shottr](https://shottr.cc/) | screenshots — just THE BEST screenshot app |
| [TRex](https://github.com/amebalabs/TRex) | text recognition (OCR) — better than Shottr's in most tasks, and so small. If Shottr catches up, I'll drop it. |
| [Maccy](https://maccy.app/) | clipboard history |
| [BetterDisplay](https://betterdisplay.pro/) | display control: resolutions, DDC brightness, colour |
| [BatFi](https://micropixels.software/apps/batfi) | battery charge limit |
| [Handy](https://handy.computer/) | speech to text, on the Mac (formerly I used [TypeWhisper](https://github.com/TypeWhisper/typewhisper-mac) and still have it installed — thanks [Quinn](https://www.youtube.com/@snazzy) for both) |
| [ProNotes](https://www.pronotes.app/) | Apple Notes add-on *(currently uninstalled; settings kept in `app_settings/`)* |
| [Folder Preview](https://apps.apple.com/de/app/folder-preview/id6698876601?l=en-GB&mt=12) | Quick Look for folders |
| [AdGuard for Safari](https://adguard.com/adguard-safari/overview.html) | ad blocking in Safari |
| [KeyboardCleanTool](https://folivora.ai/keyboardcleantool/) | locks the keyboard for cleaning (KC in the bar) |
| [OnyX](https://titanium-software.fr/en/onyx.html) | maintenance |
| [btop](https://github.com/aristocratos/btop) | system monitor in the terminal |
| [Keysmith](https://www.keysmith.app/) | stays installed — handy sometimes, but I mostly do it with scripts now |

**Audio & video:** RME [Babyface Pro](https://archiv.rme-audio.de/en/products/babyface_pro.php) (not the FS) with [TotalMix FX](https://www.rme-audio.de/totalmix-fx.html)
(faders on hotkeys via MIDI, mixer state in `app_settings/`) ·
[SoundID Reference](https://www.sonarworks.com/soundid-reference) for
headphone/speaker calibration · [foobar2000](https://www.foobar2000.org/mac)
for music · [Logi Tune](https://www.logitech.com/en-us/video-collaboration/software/logi-tune-software.html)
for my camera settings (its background service starts at login) ·
[DeskLight](#own-apps) and `keylight` for the Elgato Key Light
([Elgato Control Center](https://formulae.brew.sh/cask/elgato-control-center)
kept as fallback).

**Also on my Mac** — not part of the setup's machinery, but in daily or regular use:

| Area | Apps |
|---|---|
| AI & dictation | [ChatGPT](https://chatgpt.com/), [Claude](https://claude.ai/download), but no dedicated Gemini app, because Google is and was browser-first for a long time (I like [Helium](https://helium.computer/) — arguably the best Chromium browser right now; antigravity-cli gets used a lot and the [Antigravity](https://antigravity.google/) app gets tested along the way), [LM Studio](https://lmstudio.ai/) for local models — dictation: Handy (see above) |
| Music & practice | [Guitar Pro 7](https://www.guitar-pro.com/), [StroboTuner](https://www.katsurashareware.com/strobetuner/), [Reaper](https://www.reaper.fm/) |
| Audio tools | [MIDI Monitor](https://www.snoize.com/MIDIMonitor/) (to see what SendMIDI and TotalMix really send), Fireface USB Settings |
| Video & images | [DaVinci Resolve](https://www.blackmagicdesign.com/products/davinciresolve), [ImageOptim](https://imageoptim.com/mac), [Pixelmator Pro](https://apps.apple.com/app/id6746662575) — which I only use because I still have the 29 €/year Apple Creator Studio student subscription; after that I'll try [Affinity](https://www.affinity.studio/), [Photopea](https://www.photopea.com/) or whatever |
| Utilities | [AppCleaner](https://freemacsoft.net/appcleaner/), [Keka](https://www.keka.io/), [Rocket](https://matthewpalmer.net/rocket/) (emoji picker), [SF Symbols](https://developer.apple.com/sf-symbols/), [Xcode](https://developer.apple.com/xcode/), [MiKTeX](https://miktex.org/) (for [Texmaker](https://www.xm1math.net/texmaker/)) |
| Messaging | [Threema](https://threema.ch/), [WhatsApp](https://www.whatsapp.com/), [Signal](https://signal.org/), [Telegram](https://macos.telegram.org/) |

---

<a id="costs"></a>
## What it costs

Almost everything here is free and/or open source. These are the apps that
cost money, at **today's prices** (as shown on their sites on 10 December
2026). Where a site only shows dollars, the euro price is an estimate at
1 € ≈ 1.09 $ (same date), with the dollar price in brackets.

**The setup itself** — about **120 € once**:

| App | Price | Kind |
|---|---|---|
| [Menuwhere](https://manytricks.com/menuwhere/) | ~3 € ($3) | one-time |
| [Folder Preview](https://apps.apple.com/de/app/folder-preview/id6698876601?l=en-GB&mt=12) | 1.99 € | one-time (App Store) |
| [Shottr](https://shottr.cc/) | ~11 € ($12) | one-time (usable for free, nags after 30 days) |
| [Mouseless](https://mouseless.click/) | 49.99 € (students: 25 % off) | lifetime licence (a subscription exists too); sales now and then |
| [BatFi](https://micropixels.software/batfi) | ~14 € ($15) | one-time |
| [Remote for Mac](https://cherpake.com/apps/remote-mouse-keyboard/) | ~37 € ($39.99, Pro) | one-time; the app itself is free |
| [Threema](https://threema.com/en/pricing) | 6 € | one-time |

**Music** — about **240 € once** (about **390 €** with SoundID's speakers &
headphones edition):

| App | Price | Kind |
|---|---|---|
| [SoundID Reference](https://www.sonarworks.com/soundid-reference) | 99 € (headphones) / 249 € (speakers & headphones) | one-time |
| [Guitar Pro 8](https://www.guitar-pro.com/) | 69.95 € | one-time |
| [Reaper](https://www.reaper.fm/purchase.php) | ~55 € ($60, discounted licence) | one-time |
| [StroboTuner](https://www.katsurashareware.com/strobetuner/) | ~14 € ($15) | one-time (shareware) |

**Everything else:**

| App | Price | Kind |
|---|---|---|
| [Pixelmator Pro](https://creatorstudio.apple.com/) | 129 € / year (12.99 € / month); students 29 € / year | subscription (Apple Creator Studio) |
| [Viscosity](https://www.sparklabs.com/viscosity/) | ~15 € ($16) | one-time (30-day trial) — not in use anymore, not counted |

**In total:** about **360 € once** (about **510 €** with the bigger SoundID
edition), plus Creator Studio if you want Pixelmator Pro. The whole
keyboard-driven setup is the smallest part of it.

About Reaper: its 60-day evaluation is fully functional, and afterwards it
just keeps working — with a short reminder at every start, much like WinRAR
back in the day 🙃 Its licence does ask you to buy it once the 60 days are
over, though, and I recommend doing so: it's awesome.

Free, with optional paid upgrades I don't need:
[BetterDisplay](https://betterdisplay.pro/) (Pro ~20 €),
[Keysmith](https://www.keysmith.app/) (free up to five macros — I got a few
more by inviting people), [ProNotes](https://www.pronotes.app/) (Gold ~7 € /
month), [Rocket](https://matthewpalmer.net/rocket/) (Pro ~9 €).

> **What I actually paid:** Menuwhere, Folder Preview and Shottr — today's
> price. Mouseless — 15 €, as an early adopter.
> Guitar Pro 7 — 65 €. Reaper, StroboTuner and Threema — the normal price back
> then. SoundID Reference — the headphone edition at student price in 2019
> (39 €), sold for 40 € in 2023, then the full version used for 95 €. BatFi — free, in its early days. Pixelmator
> Pro — the student price of Creator Studio. Remote for Mac — 6 €: the
> developer's App Store listings are confusing, I found it too expensive and
> cancelled, and then a popup offered me full access for 6 €. Weird — but the
> app is extremely awesome: I use it from bed, with my desk setup and the
> external monitor as a TV. Viscosity was licensed by my university back
> then; I don't use it anymore, but it (and its SketchyBar item) stay for
> now. Nostalgia… kinda. Many of these were cheaper for me than they are
> today, thanks to student pricing or simply prices going up since.
>
> **My personal total:** about **270 € once** — about **40 €** for the setup
> itself and about **230 €** for music — plus 29 € / year for Creator Studio.

---

<a id="kept-in-mind"></a>
## Kept in mind: tools I don't need right now

Not installed (or not used) in my setup today, but good to know — for other
setups, or if something changes:

- **[Thaw](https://github.com/stonerl/Thaw)** — hides menu bar icons. A fork
  of [Ice](https://github.com/jordanbaird/Ice), and the only one that does it
  all, for free, and is maintained. I used Hidden (Bar), Ice, Bartender and
  others before (plus a few I uninstalled right away). Needs a newer macOS, and
  with SketchyBar and a hidden menu bar I don't need it right now.
- **[OnlySwitch](https://github.com/jacklandrin/OnlySwitch)** — lots of system
  toggles in one menu. Interesting, but not needed with my custom setup
  anymore. **[Vorssaint](https://vorssaint.com/)** might be a better
  alternative today.
- **[Keysmith](https://www.keysmith.app/)** — still on the Mac (see above).
- **[Hammerspoon](https://www.hammerspoon.org/)** — installed, never really set
  up. The closest thing to my "one formula-like app" wish (hotkeys, window
  and app events, Lua config), but only worth it if it could replace skhd
  *and* the glue scripts at once.
- **[Übersicht](https://tracesof.net/uebersicht/)** — desktop widgets;
  installed, never really set up. Not needed for SketchyBar, which has no
  dependencies.
- **[Raycast](https://www.raycast.com/) / [Alfred](https://www.alfredapp.com/) /
  [Rcmd](https://lowtechguys.com/rcmd/)** — see
  [Philosophy](#philosophy).

Ideas for improving this setup itself (looked at, not done yet, and why):
[docs/ideas.md](docs/ideas.md).

---

<a id="scripts"></a>
## Scripts

Everything in `bin_scripts/` is linked into `~/bin`. Shared settings and
helpers are in `lib/common.sh`; every script starts with a comment saying what
it does and who calls it.

| Script | What it does |
|---|---|
| `open_or_focus [--cold-start <s>] <app>` | bring an app to the front (and the mouse onto it), or open it |
| `chatgpt_switch [focus\|switch\|mode\|primary\|secondary\|tertiary\|status]` | switch between three isolated ChatGPT/Codex desktop profiles, toggle concurrent ↔ single mode, with HUD pill feedback ([docs/chatgpt_profiles.md](docs/chatgpt_profiles.md)) |
| `chatgpt_handover [--from P] [--to Q] [--no-switch]` | 100 % local Codex session handover: distills the active thread's rollout + live git state into a ready-to-paste continuation prompt & `/tmp/codex-handover/` archive and switches to the freshest non-limited profile |
| `ai_usage [tick\|fetch\|render\|hook\|click\|status\|install-hooks\|uninstall-hooks]` | power the `C:1:2:3:G` SketchyBar AI monitor and dropdown (5h/7d remaining quotas, Claude Code / Codex / Antigravity lifecycle & approval hooks, active-profile tracking) |
| `win_grid <layout>` | put the focused window on the grid, mouse onto it |
| `quit_script [--one]` | quit the frontmost app the way that app needs (all ChatGPT instances by default, or `--one` for just the front one), then put focus in order |
| `close_window` | close the front window, then put mouse and focus back together on the display you were on (like `quit_script`) — unless the window stayed (a tab) or you already moved the mouse |
| `custom_start` | tidy up after login and run `custom_wake` (launch agent) |
| `custom_wake` | bring the whole setup back to a known state at login (`custom_start`), on Babyface Pro USB attach/detach (`display_watcher`), or by hand — dimmed status HUD, SoundID + TotalMix FX kept open on the built-in display, desk brightness when an external monitor is connected, and Core Audio recovery if needed |
| `on_display_change` | lightweight refresh on display-only switches (`display_watcher --on-display-change`, e.g. monitor ↔ Xbox while Babyface stays attached): reloads SketchyBar and quietly restarts AltTab so it doesn't drop off-space Firefox windows |
| `restart_helpers` | restart yabai, Mouseless and Karabiner's user agent |
| `change_and_focus_display` | jump to the other display |
| `move_current_window_to_display next\|prev` | send the focused window to the next / previous display, maximised |
| `move_space_to_display [next\|prev]` | move the current space (and all its windows) to the other display, creating a blank replacement space if needed |
| `yabai_space_on_display next\|prev` | next / previous space of the current display only (wraps around) |
| `create_and_focus_new_space` | add a space on the current display and go there |
| `move_current_app_to_new_space_and_focus` | give the focused app a space of its own and go there |
| `del_empty_spaces` | remove every space that has no real windows left |
| `cycle_fullscreens_or_del_empty_spaces` | one key, two jobs: go to the next native-fullscreen space, or — if there are none — remove all empty spaces |
| `cliclick_focus [--force] [window id]` | move the mouse to the centre of a window (default: the focused one); skips automatic centring via `mouse_guard` if you already moved the mouse or pressed another key (`--force` for manual hotkeys `ctrl - <` / `rcmd - n`) |
| `still_focused <app>` | exit 0 if `<app>` is still frontmost (checked against both yabai and `lsappinfo`) and no mouse button is held — guards delayed post-open `skhd` follow-ups |
| `mouse_dock` | show the Dock by moving the mouse to it, then bring the mouse back |
| `mouse_display` | print the index of the display the mouse is on |
| `quicklook_mouse` | mouse to the centre while Finder's Quick Look is open, back when it closes (yabai signal) |
| `place_on_mouse_display` | a freshly started app opens on the display with the mouse — maximised if it came up on the other one (`DeepL` at 1737×1073, centred); `SoundID Reference`, `TotalMix FX`, `Notes` and `foobar2000` always open on the built-in display (`TotalMix FX` at 1178×770, centred), focused with the mouse following (yabai signal) |
| `show_desktop` | macOS' "Show Desktop", then put focus back in order |
| `open_folder <path \| --trash>` | open a folder (or the combined Trash) in a new Finder window on the left half, mouse on it |
| `open_in_new_window.applescript` | open every folder selected in Finder in its own new window |
| `focused_finder_path.applescript` | write the front Finder window's folder to `/tmp/finder_path` |
| `keylight` | control the Elgato Key Light over the local network |
| `keyboard_backlight` | MacBook keyboard backlight 37 % ↔ off |
| `toggle_brightness` | built-in display brightness 47 % ↔ off |
| `toggle_totalmix` | bring TotalMix FX to the front, or send it behind the other windows on its space when already focused |
| `tmx_all_anlb` | switch TotalMix FX to `ALL_ANLB` without a 48 V pop: shows a `"Turn off JBLs to avoid feedback!"` HUD pill, switches SoundID to headphones, charges 48 V silently for 4 s via `48V_MUTE` (Snapshot 6), maxes SoundID output, then unmutes into `ALL_ANLB` (Snapshot 4) |
| `tmix-volume up\|down` | move a TotalMix FX fader by one step over MIDI |
| `tmix-feedback-listener` | keep the TotalMix fader position up to date |
| `tmx_hotkey <key>` | send one key to TotalMix FX, then quit it again (legacy; `custom_wake` now keeps TotalMix open and uses MIDI) |
| `close_soundid` | close the SoundID Reference window (presses its own close button through Accessibility) |
| `radio` | start / stop my favourite radio station (mpv in the background) |
| `macos_background_noise` | start / stop a rain recording as background noise |
| `yt-clip.sh` | download the clipboard URL with yt-dlp in a self-closing iTerm window |
| `qdl`, `update_qobuz_env` | Qobuz command-line tool and the refresh of its settings |
| `deepl_start` | focus DeepL if running, or cold-start it at 1737×1073 centred on the mouse's display (via `place_on_mouse_display` + `center_on_display` fallback) and reload once ready |
| `thunderbird_start` | open Thunderbird on a fresh space of the mouse's display, or jump to it |
| `threema_start` | open Threema, or focus it |
| `quit_all_apps.applescript` | quit every app with a window, Finder and Keysmith stay (`qaa`) |
| `paste_shortened_url.applescript` | replace a URL on the clipboard with a TinyURL link |
| `type_char <text>` | insert Unicode characters (`²`, `³`) everywhere including Spotlight via a transient clipboard paste (restores previous clipboard, ignored by Maccy) |
| `app_settings` | keep the settings of my vital apps in this repo |
| `ug` | "update GitHub": commit and push this setup |
| `brewup` | update everything from Homebrew and the Mac App Store |
| `razpatch` | patch yabai's scripting-addition loader so it loads again |
| `yabaitoggle "<command>"` | flip a yabai setting on / off |
| `yabai_debug` | scratch script for debugging, result in `~/Desktop/yabai_debug.txt` |

---

<a id="caveats"></a>
## Caveats

- **Displays**: designed for two displays at most — the internal one and one
  external 27" 1440p display (to the left). The built-in display's ID and the
  19 px offset that compensates for the menu bar / SketchyBar / the notch are
  in `lib/common.sh`; window sizes like 1800 × 1131 are in `skhd/`. Some click
  positions are fixed on purpose — I change them when an app changes.
- **Dependencies**: many apps are needed; the `Brewfile` installs them. Most
  are free — the paid ones and what they cost are in
  [What it costs](#costs).
- **Timing**: chosen by feel — 3's and 7's ([Philosophy](#philosophy)).
- **[brightness](https://github.com/nriley/brightness)** (used by
  `toggle_brightness`) has to be
  ["installed from source"](https://github.com/nriley/brightness/pull/36#issuecomment-2835998750)
  to work. Installing it via Homebrew the normal way doesn't work.
- **`razpatch`**: patches yabai's scripting-addition loader (`yabai.osax`'s
  capability flags `0x81` → `0x80`) and re-signs it. Run it after macOS
  updates if yabai's scripting addition stops working.
- **SIP**: partially disabled for yabai's scripting addition.
- **Workarounds**: some lines exist only because an app misbehaves (a wait
  here, a second focus there). They're commented where they live; when an app
  fixes its bug, the workaround can go.

---

<a id="thanks"></a>
## Thanks

To the people whose work and ideas this setup is built on (more to come as
they come to mind):

- [Quinn](https://www.youtube.com/@snazzy) — for Handy and TypeWhisper, and
  for so many good Mac tips
- [asmvik](https://github.com/asmvik) — skhd and yabai, the heart of this setup
- [Felix Kratz](https://github.com/FelixKratz) — SketchyBar
- [lwouis](https://github.com/lwouis) — AltTab
- [emreyolcu](https://github.com/emreyolcu/drag-scroll) — the original
  drag-scroll that DragScroll is a rewrite of
- [pqrs.org](https://karabiner-elements.pqrs.org/) — Karabiner-Elements

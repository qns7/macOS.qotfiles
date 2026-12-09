# "maqOS / macOSmax" : My Custom macOS Setup

Keyboard-driven macOS on a MacBook (built-in display + one external 1440p
monitor) with a Keychron Q1: Karabiner-Elements, skhd, yabai, SketchyBar and a
collection of small scripts. **The complete, always-current hotkey list is in
[docs/hotkeys.md](docs/hotkeys.md)** — it's generated from the config files.
---

## General Information & Philosophy
---

- This description/readme is just an overview. For all the details please check the dotfiles directly, which get updated very often 😬
- The following applies throughout: `alt = opt(ion)` and hotkeys = shortcuts.
- I only used Windows and Linux all my life - until April 2024. Back then I bought my first MacBook; and since then I am continuously working on my setup, which I now want to share here.
- I do not use macOS' hiding or minimizing at all, which is why I "deactivated" the corresponding hotkeys completely ([see below](#anchor1)).
- I use my Dock at the left side with no permanent item in there besides the two non-removable stock items Finder and Trash. It is set to autohide with no delay ([OnyX](https://titanium-software.fr/en/onyx.html) or using the according terminal command).
- For my mouse setup I use [Yabai](https://github.com/koekeishiya/yabai)'s [mouse support features](https://github.com/koekeishiya/yabai/wiki/Configuration#mouse-support) as well as [LinearMouse](https://linearmouse.app/). Every mouse with the widely available "5 buttons layout" will work.
- Everywhere I can I use cable versions of my peripherals (or even of all my devices in general), since personally the general wireless hype makes mostly no sense to me: Batteries die, are bad for the environment and the performance is always worse than with their cable counterparts. And I don't care if there is a cable from my keyboard, mouse, speaker, headphones or ... to my computer or the corresponding device(s) involved. As long as all cables are well managed I am happy. Honestly... I like the look of well-organized cables more than no cables.
- I don't like using [Raycast](https://www.raycast.com/), [Alfred](https://www.alfredapp.com/) or some similar "launcher" since the corresponding inbuilt macOS' features like Spotlight and the Emoji Picker are good enough for me.  
  First Tip: Spotlight in use with DuckDuckGo as your default search engine gives you the ability to write for example "yt! Queens of the Stone Age Paper Machete" and by pressing `cmd - b` it will open your default browser with the corresponding results on YouTube. There are many such "shebangs" for DuckDuckGo.  
  Second Tip: macOS' Emoji Picker is faster if you use it with the stock hotkey `ctrl + cmd - space` or any other custom hotkey other than macOS' "**Press 🌐 key to**" function. My guess is that the system needs time to check if you are holding or pressing Globe/fn and therefore there occurs this slight delay so many are annoyed by. Using it with another dedicated hotkey isn't as fast as [Raycast](https://www.raycast.com/)'s Emoji Picker or [Rocket](https://matthewpalmer.net/rocket/) for example, but fast enough for me.
- Many people praise the use of the so called hyper key (`ctrl + shift + alt + cmd`) for app launching and other stuff, where they use [BetterTouchTool](https://folivora.ai/), [Keyboard Maestro](https://www.keyboardmaestro.com/main/), [Karabiner Elements](https://karabiner-elements.pqrs.org/), [Skhd](https://github.com/koekeishiya/skhd) or similar tools to remap the Capslock key to this hyper key and open/focus apps with it. I use the Control key for this instead, while reserving the hyper key for special cases.  
  Another tip: Check out [Rcmd](https://lowtechguys.com/rcmd/) which seems to be a cool solution too.
- I used to use [Keysmith](https://www.keysmith.app/) quite a bit for quick debugging and testing, since it's super convenient, but in the end I can implement all the stuff I came across within a year via bash or osascript (AppleScript) using jq, cliclick and all these awesome Homebrew formulae. Most of the time it's even faster this way.
- I want to have my setup quite minimal in the sense that I want to use as few apps as possible and consume as few resources as possible. That said, I DO use quite a few apps to get my setup to the state I want it to be. 😂 It would be cool to have ONE all-in-one app, preferably just a "formula" like [Skhd](https://github.com/koekeishiya/skhd) + [Yabai](https://github.com/koekeishiya/yabai), with no UI but a very clean way to manage the config in dedicated dotfiles.
- [Sketchybar](https://github.com/FelixKratz/SketchyBar) replaces the stock menubar and shows the system information I want to see up there while also having some other important "active"/clickable features I like. The stock menubar is set to autohide and also made invisible using Yabai. The visibility is quickly toggleable so that the menubar is still usable if needed. Also: 1. the "System Status Bar" is only visible on the inbuilt screen, while the external screen has no permanent bar at all. 2. Additionally you gain a few pixels under the notch on the inbuilt screen.
- For hiding menubar icons I use Thaw (switched from [Ice](https://github.com/jordanbaird/Ice), which appears to no longer be actively developed).
- BatFi handles battery charge management / charge limiting.


## Repository
---

This repo *is* `~/.config`. Files that apps expect elsewhere are symlinked from
here by `install.sh`, so editing either path edits the repo.

| Path | What |
|---|---|
| `skhd/` | hotkeys ([skhd](https://github.com/koekeishiya/skhd)); `skhdrc` loads the other files |
| `karabiner/karabiner.json` | key remapping ([Karabiner-Elements](https://karabiner-elements.pqrs.org/)) |
| `yabai/yabairc` | window manager ([yabai](https://github.com/koekeishiya/yabai)) |
| `sketchybar/` | status bar: `sketchybarrc`, `items/`, `plugins/` |
| `bin_scripts/` | the scripts behind the hotkeys, linked into `~/bin` |
| `lib/common.sh` | shared settings and helpers for all scripts (display ID, Key Light address, colours, …) |
| `zsh_configs/` | `.zshrc`, `.zprofile`, `.pydoro.ini`, `keyboard_info.txt` |
| `launchagents/` | login items (`custom_start`, TotalMix feedback listener) |
| `linearmouse/`, `btop/`, `mouseless_gh-backup/` | app settings |
| `tools/` | Swift source of `capslock_off`; `hotkeys_doc.py` generates `docs/hotkeys.md` |
| `docs/` | [hotkeys.md](docs/hotkeys.md), [sudoers.md](docs/sudoers.md) |
| `Brewfile` | everything installed via Homebrew and the App Store |

**Set up a Mac**

```bash
git clone https://github.com/qns7/macOS.qotfiles.git ~/.config
~/.config/install.sh                       # links, launch agents, git hook (safe to re-run)
brew bundle --file=~/.config/Brewfile      # apps and tools
```

Then add the sudo rules from [docs/sudoers.md](docs/sudoers.md). Private,
machine-specific settings (e.g. the weather location) go in `~/.zshrc.local`,
which is never committed.

**Save changes:** `ug` (or `ug -n` for a dry run) — refreshes the Brewfile, the
launch agents, the Mouseless config and `docs/hotkeys.md`, then commits and
pushes. A pre-commit hook ([gitleaks](https://github.com/gitleaks/gitleaks),
rules in `.gitleaks.toml`) blocks commits that contain secrets, passwords, MAC
addresses or GPS coordinates.

## How a key press travels
---

```
keyboard (MacBook or Q1/QMK)  →  Karabiner-Elements  →  skhd  →  app
```

Karabiner changes keys first: **caps lock** = ctrl when held / esc when tapped,
**tab** = ctrl / tab, **space** = fn / space, the physical **ctrl** key = fn,
**esc** = F19, ctrl + **I J K L** = arrow keys (the arrow keys themselves are
switched off). skhd then turns key combinations into commands. So in this
README, `ctrl` means caps lock (or tab) held, and `fn` the physical ctrl key
(or space held).

## Keyboard Setup
---

I use a Keychron Q1 (V1, ISO Germany) as my external keyboard beside my laptop when I'm at home since 2022. Its QMK keymap mimics the built-in keyboard as closely as possible:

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

The extra keys (`skhd/q1_specific`):

| Key | Action |
|---|---|
| `F13` / `shift - F13` | Elgato Key Light on/off / full brightness and back (`keylight`) |
| `F14` / `shift - F14` | mute ([SwitchAudioSource](https://github.com/deweller/switchaudio-osx)) / open or quit RME TotalMix FX |
| `P1` / `P2` | MIDI to [Sonarworks SoundID Reference](https://www.sonarworks.com/soundid-reference) ([SendMIDI](https://github.com/gbevin/SendMIDI)) |
| `shift - P1` / `shift - P2` | MIDI to TotalMix FX |
| `P3` | right shift when held, return when tapped (Karabiner) |
| `F15`–`F18` (fn layer) | Mission Control, Spotlight, Dictation, Do Not Disturb |

The option "Use F1, F2, etc. keys as standard function keys" can be toggled with a SketchyBar item ([see below](#anchor2)). It only affects the built-in keyboard, which honestly is a feature and not a bug in my case.

## Hotkeys
---

Since the _Control_ key has basically no function in macOS other than inside the Terminal I use it as my main "appswitcher-key" and for other stuff, while dedicating the few system functions & features which use the _Control_ key in macOS' stock config to other hotkeys. With `.blacklist` in skhdrc (Ghostty, iTerm2, Maccy, Terminal, Windows App) I keep a functioning _Control_ key where I need it.

My goal is to have a few modifiers (or modifier-pairs) which together with the available "action keys" control my whole system in kind of a layer-like setup:
`Control`, `Option + Command`, `Option`, `Command` and `Globe/fn`.
That's in theory not at all different from the goal of basically every keyboard usage or "layout", I agree, but having your own system and building it "from the ground up" seemed logical to me, since I myself can choose placements, priorities and modifier layering and depth; while making it very easy for me to experiment, maintain and bugfix quickly.
Another benefit of this is that one basically doesn't have to achingly remember hotkeys as usual, because choosing and setting them up does half the job for you imho.

One main feature of the whole setup is that the mouse follows the focus and also the focus follows the mouse, which makes everything super fast. ([Yabai](https://github.com/koekeishiya/yabai) & [AltTab](https://github.com/lwouis/alt-tab-macos))

<a id="anchor1"></a>

Many of the stock macOS' hotkeys I have either deactivated directly in `System Settings > Keyboard > Keyboard Shortcuts...` or (in case of the ones that are "stock" and not changeable UI-wise) I overwrote them with skhd, either with new functions or with `return` (`skhd/deactivation_of_stock_hotkeys`), e.g. `alt + cmd - h : return   # hide others`.

Below is a selection to give an idea of the "system"; **everything** is in [docs/hotkeys.md](docs/hotkeys.md).

#### Remark

I don't use [Yabai](https://github.com/koekeishiya/yabai)'s tiling feature, instead I just use the floating window management.

> Why don't you use the newly available inbuilt window management features of macOS then?

Because they are, like the switching of spaces (virtual desktops), way too slow for me because of their animations which cannot be disabled completely.
Warning: To use [Yabai](https://github.com/koekeishiya/yabai) to its fullest one has to deactivate SIP (e.g. for fast space switching).

---
### Window Management
---

| Hotkey | Laptop keyboard | Action |
|---|---|---|
| `ctrl - up` | `fn - i` | fill the screen |
| `ctrl - down` | `fn - k` | built-in screen size (1800 × 1131), centred |
| `ctrl - left` / `right` | `fn - j` / `l` | left / right half |
| `ctrl + cmd - up` / `down` | `fn + cmd - i` / `k` | top / bottom half |
| `ctrl - ü` `+` `ä` `#` | `fn - p` `ü` `ö` `ä` | quarters |
| `ctrl + alt - down` | `fn + alt - k` | centre |
| `ctrl + cmd - left` / `right` | `fn + cmd - j` / `l` | to the previous / next display, maximised |


---
### Space and Display Management
---

| Hotkey | Action |
|---|---|
| `alt + cmd - ^` | **App Exposé** |
| `alt + cmd - 1` / `2` | previous / next space on the current display (removes empty spaces on the way; with `ctrl` it doesn't) |
| `alt + cmd - 3` | **Mission Control** |
| `alt + cmd - w` | new space on the current display |
| `ctrl + alt + cmd - w` | move the whole app in front to a new space |
| `alt + cmd - e` | jump to the other display |
| `alt + cmd - d` | next native-fullscreen space, or remove all empty spaces if there is none |
| `ctrl - -` / `fn - y` | restart yabai |

---
### Window (and App) Switching
---

`alt + cmd - tab` : **Move Focus To Next Window** (`fn + alt - tab` also maximises it)

`cmd - tab / ^ / q / w / esc` : Show windows from applications : All apps, Show windows from Spaces : Visible Spaces, Show windows from screens : Screen showing AltTab, Show minimized windows : Show, Show hidden windows : Show, Show fullscreen windows : Show, Order windows by : Recently Focused First / go up instead of down listwise / quit app / close window / exit listview ([AltTab](https://github.com/lwouis/alt-tab-macos))

`alt - tab / ^ / q / w / esc` : Show windows from applications : All apps, Show windows from Spaces : All Spaces, Show windows from screens : All screens, Show minimized windows : Show, Show hidden windows : Show, Show fullscreen windows : Show, Order windows by : Alphabetical Order / go up instead of down listwise / quit app / close window / exit listview ([AltTab](https://github.com/lwouis/alt-tab-macos))

---
### Apps: the ctrl layer
---

`ctrl` + key opens or focuses an app; with `cmd`, `alt` or `alt + cmd` the same key opens related apps.

| Key | `ctrl` | `ctrl + cmd` | `ctrl + alt` | `ctrl + alt + cmd` |
|---|---|---|---|---|
| 1 2 3 | ChatGPT · Claude · Helium | previous · play/pause · next track | | |
| 4 | texmaker | DiffChecker | | |
| Q | **Notes** | **quit the app in front** (`quit_script`) | | |
| W | **TextEdit** | close the window | **Pages** | move app to a new space |
| E | **Finder** at ~/Shelf | Finder to the front | Karabiner-Elements | other display (yabai) |
| R | Reaper | DaVinci Resolve | **Reminders** | |
| T | Terminal ([iTerm2](https://iterm2.com/) hotkey window) | texmaker | Trash in a new window | Terminal in the front Finder folder |
| Z | Zoom | | | |
| O | OBS | | | |
| P | PDFGear | **Passwords** | Pixelmator Pro | |
| A | [Foobar2000](https://www.foobar2000.org/mac) | | play / pause Foobar2000 | |
| S | **Safari** | Finder at Screenshots | **System Settings** | |
| D | show the Dock (`mouse_dock`) | | DeepL | Finder at Downloads |
| F | Firefox | **Native Fullscreen** | **Freeform** | **Feedback Assistant** |
| H | Helium | | | |
| < | mouse to the focused window | **Screenshot Options** | | |
| Y | [Shottr](https://shottr.cc/) fullscreen screenshot | focus the window under the mouse | | Ipe |
| X | Shottr area screenshot | [TRex](https://github.com/amebalabs/TRex) to the front | | texmaker |
| C | Shottr | show the time for 3.7 s | TRex OCR | **Calculator** |
| V | VS Code | IINA | Windows App | OBS virtual camera |
| B | [Thunderbird](https://www.thunderbird.net/) | | | |
| N | Threema | WhatsApp | | |
| M | **FaceTime** | | | |
| space | | **Character Viewer** | **Spotlight** | |

`ctrl + shift` + key: **Quick Note** (Q) · wake-up routine `custom_wake` (W) · radio (R) · paste date / time (T) · **Photos** (P) · restart AltTab (A) · show desktop (D) · download the browser tab's video with yt-dlp (Y) · paste the clipboard URL shortened (V) · background rain sounds (B) · restart Mouseless (M) · menu bar on/off (return)

---
### The fn layer and Karabiner keys
---

| Hotkey | Action |
|---|---|
| `fn - 2` `3` `8` `9` `ß` `q` `e` `+` `<` `m` | ² ³ [ ] \ @ € ~ \| µ (`fn - 7` → \ via Karabiner) |
| `fn - y` / `fn - x` | restart yabai / reload SketchyBar |
| `fn - b` | set the Key Light brightness |
| `fn - t` | Strobe Tuner |
| `fn - f*` | **F\* / Special Function** |
| `fn - left / up / down / right` | **Home / Page Up / Page Down / End** |
| `esc` (= F19) / `fn - esc` / `alt - esc` | keyboard backlight / sleep now / built-in display on/off |
| `alt - f1` / `f2`, `alt - f11` / `f12` | **Brightness / Volume** in fine steps |
| `alt - f10` | **Mute** |
| hyper + `J` `K` `L` | rewind · play/pause · fast-forward |
| right `cmd` + `U I O J K L` / `M , .` / `- ö ä #` | scroll / left, middle, right click / move the mouse |
| left `cmd` tapped alone | Mouseless overlay |
| hyper + mouse buttons 2 / 3 | headphone volume (TotalMix FX fader) |
| `alt - delete` / `cmd - delete` | delete the word / the rest of the line to the right |
| `space` (Finder) | "pimped" Quick Look ([Folder Preview](https://apps.apple.com/de/app/folder-preview/id6698876601?l=en-GB&mt=12), 2$) |

### Mouse and Trackpad Actions & Gestures
---

`ctrl - left_button` (drag) : move window ([Yabai](https://github.com/koekeishiya/yabai))

`ctrl - right_button` (drag) : resize window ([Yabai](https://github.com/koekeishiya/yabai))

`cmd - right_button` : left menubar content ([Menuwhere](https://manytricks.com/menuwhere/))

`scrollwheel_button / three_finger` : classic "middle_click-functions" like opening and closing tabs in the browser, pasting marked text in the terminal, etc.. ([MiddleClick](https://github.com/artginzburg/MiddleClick))

`shift + scrolling` : horizontal scrolling

`alt (+ shift) + scrolling` : faster (horizontal) scrolling ([LinearMouse](https://linearmouse.app/))

`forwards_button / backwards_button` : "universal back and forward" ([LinearMouse](https://linearmouse.app/))

`alt - forwards_button` : smart zoom ([LinearMouse](https://linearmouse.app/)) (only mouse)

`alt - backwards_button` : `cmd - 0` = often zooms out ([LinearMouse](https://linearmouse.app/)) (only mouse)

`alt + cmd - left_button` = `alt + cmd - left_arrow` : often moves to the tab on the left ([LinearMouse](https://linearmouse.app/)) (only mouse)

`alt + cmd - right_button` = `alt + cmd - right_arrow` : often moves to the tab on the right ([LinearMouse](https://linearmouse.app/)) (only mouse)

`alt + cmd - forwards_button` : toggle stock menubar visibility (cf. [last Sketchybar item](#anchor3)) ([Yabai](https://github.com/koekeishiya/yabai)) (only mouse)

`three_finger_up` : **Mission Control** (only trackpad)

`three_finger_down` : **App Exposé** (only trackpad)

---

---
### Caveats
---

- **Display/Monitor-Setups** : designed for two displays at most, the internal one and one external 27" 1440p display (to the left). The built-in display's ID and the 19 px menu-bar offset are in `lib/common.sh`; window sizes like 1800 × 1131 are in `skhd/`.
- **Dependencies** : many apps are needed and mentioned all over this readme; the `Brewfile` installs them. They are all free except [Menuwhere](https://manytricks.com/menuwhere/) (3$) and [Folder Preview](https://apps.apple.com/de/app/folder-preview/id6698876601?l=en-GB&mt=12) (2$).
- **Timing** : the waits in the scripts (`sleep 0.37`, `0.73`, `1.37`, `3.7` …) are chosen by feel, not measured minimums — I just like 3s and 7s. A personal touch.
- [Brightness](https://github.com/nriley/brightness) has to be ["installed from source"](https://github.com/nriley/brightness/pull/36#issuecomment-2835998750) to work. Installing it via Homebrew the normal way doesn't work.
- **`razpatch`** : a helper script that patches `yabai.osax`'s capability flags (`0x81` → `0x80`) and re-signs the binary. Run this after macOS updates if Yabai's scripting addition stops working.

## System Status Bar ([Sketchybar](https://github.com/FelixKratz/SketchyBar))
---

Screenshot-Example (may not reflect current state):
![Screenshot 2025-05-01 at 17 24 59](https://github.com/user-attachments/assets/d9ab624a-3599-446c-871a-c95dfa9fd40e)

---
### Explanation of [Sketchybar](https://github.com/FelixKratz/SketchyBar) items (left to right)
---
- **_Monitor / MacBook_**: external or built-in display focused (dimmed if there are empty spaces, orange if there are fullscreen spaces) [clickable: restart yabai, Mouseless and Karabiner]
- **Numbers**: spaces on the current display . current space : windows on the current space . apps on the current space (above 9 as letters: A = 10, …)
- **Text**: the app in front (orange: iTerm2)
- **Battery**: percent, `C` charging / `B` on battery, `FF` = 100 %
- **Disks**: used percent of the internal disk `I` . the external disk `E` . the Screenshots volume `S` [clickable: Disk Utility]
- **Memory**: swap in tenths of a GB `S` . used memory in percent `R`, coloured by memory pressure [clickable: Activity Monitor]
- <a id="anchor2"></a>**FN / SF**: "Use F1, F2, etc. keys as standard function keys" [clickable: toggle]
- **KC**: [KeyboardCleanTool](https://folivora.ai/keyboardcleantool/) cleaning mode [clickable: on/off]
- "**Behind the notch**": shut down and restart [clickable]
- **Audio** (right of the notch): volume, `AI` for the audio interface, `XX` muted, `FF` 100 % : output device [clickable: SoundID Reference]
- **_Envelope_ / XX**: new mail / [Thunderbird](https://www.thunderbird.net/) not running [clickable: open Thunderbird]
- **CAM**: [Logi Tune](https://www.logitech.com/en-us/video-collaboration/software/logi-tune-software.html) [clickable: open]
- **ELG**: [Elgato Control Center](https://formulae.brew.sh/cask/elgato-control-center) [clickable: open/quit]
- **REM**: [Remote for Mac](https://cherpake.com/apps/remote-mouse-keyboard/) [clickable: start/quit]
- **CFW**: [Cloudflare WARP](https://formulae.brew.sh/cask/cloudflare-warp) [clickable: connect/disconnect]
- **VPN**: [Viscosity](https://formulae.brew.sh/cask/viscosity#default) [clickable: connect/quit]
- <a id="anchor3"></a>**Numbers**: date (DD.MM) [clickable: show the time] : day of the week : week of the year (orange while the menu bar is shown) [clickable: menu bar on/off]

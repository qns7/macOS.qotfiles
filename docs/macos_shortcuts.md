# macOS Stock Shortcuts — Complete Reference

Complete inventory of stock macOS keyboard shortcuts on this Mac — including
System Settings (`AppleSymbolicHotKeys`), undocumented WindowServer / kernel
diagnostic chords (`sysdiagnose`, `stackshot`, Wi-Fi diagnostics), Globe (`fn`)
shortcuts, macOS window tiling, AppKit text-field (Emacs) bindings, Finder
shortcuts, and global menu-bar shortcuts — mapped against how this setup
handles each one.

Verified directly against this Mac's `macos/symbolichotkeys.plist`, Apple's
`DefaultShortcutsTable.xml` / `DefaultSpacesShortcuts.xml`, AppKit's
`StandardKeyBinding.dict`, `man sysdiagnose`, `skhd/`, and `karabiner/`.

**Custom hotkeys** (generated from `skhd/` and `karabiner/karabiner.json`) live
in [docs/hotkeys.md](hotkeys.md).

---

## How macOS intercepts keys (lowest → highest layer)

| Layer | Who intercepts | Can `skhd` block it? | Notes |
|---|---|---|---|
| **0. Hardware / Power** | SMC / Apple Silicon PMU / IOHID | No | Power / Touch ID chords, hardware reboot |
| **1. Kernel / WindowServer diagnostics** | `IOHIDEventSystem` / `sysdiagnose` / WindowServer | **Not reliably** (`CGEventTap` sits above some IOHID hooks) | Karabiner's DriverKit virtual HID *can* block these before WindowServer sees them |
| **2. `AppleSymbolicHotKeys`** | WindowServer (`com.apple.symbolichotkeys.plist`) | Usually yes, or switch off in System Settings | Saved in `macos/symbolichotkeys.plist` (91 off, 18 on) |
| **3. Globe (`fn`) & Window Tiling** | WindowServer / AppKit `Window → Move & Resize` | Yes (except bare `fn` tap → set `AppleFnUsageType=0`) | Many `fn` chords aren't shown in System Settings |
| **4. App Menu Bar & `NSUserKeyEquivalents`** | Frontmost app (`AppKit`) | Yes (`skhd` sees keys before the app) | Standard `cmd` shortcuts; bypassed in `.blacklist` apps |
| **5. Text Fields (`StandardKeyBinding.dict`)** | Focused `NSTextView` / text field | Yes (`skhd` sees keys before the app) | Cocoa/Emacs `ctrl-*` bindings; stay active in `.blacklist` terminals |
| **6. App-specific (Finder, …)** | Frontmost app only | Yes (via app blocks in `skhd`) | e.g. `Finder` Trash / Quick Look overrides |

*German ISO keyboard notes:* `0x29` `ö` · `0x27` `ä` · `0x21` `ü` · `0x1E` `+`
· `0x2A` `#` · `0x2C` `-` · `0x2B` `,` · `0x2F` `.` · `0x32` `<` · `0x0A` `^`
· `0x1B` `ß` · `0x18` `´`.  
`hyper` = `ctrl + alt + shift + cmd`.

---

## 1. Deep / Undocumented System, Diagnostic & Emergency Chords

These are wired directly into WindowServer, `sysdiagnose`, or hardware — most
never appear in System Settings.

| Shortcut | Where defined | What macOS does | Status here |
|---|---|---|---|
| `ctrl + alt + shift + cmd - .` (`hyper - .`) | WindowServer / `sysdiagnose` (`man sysdiagnose`) | **Full `sysdiagnose` + `stackshot`**: screen briefly flashes, collects system/kernel/audio/BT/Wi-Fi logs for 2–5 min, opens `/private/var/tmp/sysdiagnose_*.tar.gz` in Finder | **Active (deep OS)** — avoid binding `hyper - .`; block in Karabiner if accidental triggers occur |
| `ctrl + alt + shift + cmd - ,` (`hyper - ,`) | WindowServer / `stackshot` | **`stackshot` / sysdiagnose variant**: triggers kernel + user thread stack snapshot (screen flash / log capture) | **Active (deep OS)** — avoid binding `hyper - ,` |
| `ctrl + alt + shift + cmd - w` (`hyper - w`) | WindowServer / Wi-Fi Diagnostics | **Wireless / Wi-Fi Diagnostics** capture bundle | **Active (deep OS)** — avoid binding `hyper - w` |
| `fn - ,` / `fn - .` | macOS Globe / diagnostics (some builds) | Sysdiagnose trigger variant (noted in `skhd/fn_hotkeys`) | Left unused in `skhd/fn_hotkeys` |
| `alt + cmd - esc` | WindowServer | **Force Quit Applications** dialog | **Active (kept)** |
| `ctrl + cmd - q` | WindowServer | **Lock Screen** | Overridden → `quit_script` (`skhd/ctrl_hotkeys`) |
| `shift + cmd - q` | LoginWindow / Apple menu | **Log Out** (with confirmation dialog) | **Active (kept)** |
| `shift + alt + cmd - q` | LoginWindow / Apple menu | **Log Out immediately** (no confirmation) | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `cmd - tab` / `shift + cmd - tab` | Dock / WindowServer | Stock macOS App Switcher | Intercepted by **AltTab** |
| `alt - tab` | — (stock macOS unbound) | — | Intercepted by **AltTab** (all spaces/screens) |
| `ctrl + shift - power` | Hardware / WindowServer | Put displays to sleep immediately | **Active (hardware)** |
| `ctrl + cmd - power` | Hardware / PMU | Force restart (no save dialog) | **Active (hardware)** |
| `ctrl + alt + cmd - power` | Hardware / LoginWindow | Quit all apps & shut down | **Active (hardware)** |
| `alt + cmd - power` | Hardware / LoginWindow | Sleep immediately | **Active (hardware)** (also `fn - esc` via Karabiner) |
| **Touch ID / Power × 3** | Hardware / Universal Access | Accessibility Shortcuts sheet | **Active (hardware)** |

---

## 2. System Settings → Keyboard Shortcuts (`AppleSymbolicHotKeys`)

Saved in `macos/symbolichotkeys.plist`: **109 entries** total (**18 enabled**,
**91 disabled**).

### 2a. Currently ENABLED (18 entries)

**Intentionally active or remapped (11):**

| ID | Category | Action | Stock default | Current binding | Used by |
|---:|---|---|---|---|---|
| `27` | Keyboard | Move focus to next window | `cmd - <` (US `` ` ``) | `hyper - tab` | `skhdrc` (`alt + cmd - tab`, `fn + alt - tab`) |
| `28` | Screenshots | Save picture of screen as file | `shift + cmd - 3` | `hyper - y` | Manual / backup (Shottr handles `ctrl - y/x/c`) |
| `33` | Mission Control | Application windows (App Exposé) | `ctrl - down` | `hyper - ^` | `skhdrc` (`alt + cmd - ^`) |
| `36` | Mission Control | Show Desktop | `F11` | `hyper - d` | `bin_scripts/show_desktop` (`fn - d`, `ctrl + shift - d`) |
| `79` | Mission Control | Move left a space | `ctrl - left` | `hyper - 1` | `bin_scripts/yabai_space_on_display` (in Mission Control) |
| `81` | Mission Control | Move right a space | `ctrl - right` | `hyper - 2` | `bin_scripts/yabai_space_on_display` (in Mission Control) |
| `98` | App Shortcuts | Show Help menu | `shift + cmd - ?` (`-` on DE) | `shift + cmd - ß` (`?` on DE) | **Active stock** |
| `159` | Keyboard | Show contextual menu | `ctrl - return` | `ctrl - return` | **Active stock** (kept) |
| `184` | Screenshots | Screenshot & recording options | `shift + cmd - 5` | `hyper - <` | `skhd/ctrl_hotkeys` (`ctrl + cmd - <`) |
| `190` | Mission Control | Quick Note | `fn - q` | `hyper - n` | `skhd/ctrl_hotkeys` (`ctrl + shift - q`) |
| `238` | Windows | Center window (macOS tiling) | `fn + ctrl - c` | `fn + ctrl - c` | `skhd/window_space_…` (`ctrl - down`, `ctrl + alt - down`, `fn - k`, `fn + alt - k`), DeepL, Strobe Tuner, Logi Tune |

**Legacy / subtle entries still enabled in `macos/symbolichotkeys.plist` (7):**

| ID | Category | Action | Current binding | Note |
|---:|---|---|---|---|
| `34` | Mission Control | Mission Control *(slow animation)* | `fn + ctrl + shift - up` | Left enabled when ID `32` (`ctrl - up`) was turned off |
| `51` | Legacy / Dock | Legacy Dock / focus symbolic hotkey | `alt + cmd - ´` | Not listed in modern System Settings UI (ID `52` is modern Dock hiding, which is off) |
| `55` | Display | Decrease display brightness *(prefs)* | `fn + alt - F14` | Opens Display Settings (`skhd/deactivation_of_stock_hotkeys` blocks `alt - f14` without `fn`) |
| `56` | Display | Increase display brightness *(prefs)* | `fn + alt - F15` | Opens Display Settings (`skhd/deactivation_of_stock_hotkeys` blocks `alt - f15` without `fn`) |
| `62` | Legacy | Show Dashboard | `F12` | Legacy macOS Dashboard (removed in Catalina+; harmless no-op) |
| `63` | Legacy | Show Dashboard *(slow animation)* | `shift - F12` | Legacy macOS Dashboard (harmless no-op) |
| `176` | Siri / Assistive | Legacy Siri / Ironwood hotkey | `ctrl + shift - s` | Not shown in standard Keyboard Shortcuts UI; check before binding `ctrl + shift - s` |

### 2b. Disabled in `macos/symbolichotkeys.plist` (91 entries, all `enabled = false`)

| Category | IDs | Stock defaults (all switched OFF) |
|---|---|---|
| **Dock** | `52` | `alt + cmd - d` (Turn Dock hiding on/off) |
| **Display** | `53`, `54` | `F14` / `F15` (Decrease / Increase brightness) |
| **Mission Control / Exposé** | `32`, `35`, `37`, `80`, `82`, `163`, `175`, `222`, `260` | `ctrl - up` (Mission Control), slow Exposé/Desktop/Spaces, Notification Center, DND, Stage Manager, `cmd - esc` (Game Overlay) |
| **Spaces 1–16** | `118`–`130` *(131–133 unset)* | `ctrl - 1..0`, `ctrl + alt - 1..6` |
| **Windows (Sequoia+ Tiling)** | `233`, `235`, `237`, `239`–`251`, `256`–`258` | `cmd - m` (Minimize), Zoom, `fn + ctrl - f` (Fill), `fn + ctrl - r` (Previous Size), `fn + ctrl - arrows` (Halves), `fn + ctrl + shift - arrows` (Arrange), Quarters, Full Screen Tiles *(ID `238` Center stays ON)* |
| **Keyboard Navigation** | `7`–`13`, `57` *(156 unset)* | `ctrl - F1..F8` (Keyboard access, Menu Bar, Dock, Active window, Toolbar, Floating window, Tab focus, Status menus); `ctrl + shift - space` (Trackpad Handwriting) |
| **Input Sources** | `60`, `61` | `ctrl - space` (prev), `ctrl + alt - space` (next) |
| **Screenshots** | `29`, `30`, `31` *(181–182 unset)* | `ctrl + shift + cmd - 3`, `shift + cmd - 4` (was `hyper - x`, now Shottr), `ctrl + shift + cmd - 4`, Touch Bar (`6`) |
| **Spotlight & Apps** | `64`, `65`, `160` | `cmd - space` (Spotlight — triggered via `0xB1` on `ctrl + alt - space` / Q1 `F16`), `alt + cmd - space` (Finder search), Show Apps (`hyper - l` Launchpad) |
| **Presenter Overlay** | `223`, `224` | Small / Large Presenter Overlay |
| **Accessibility / Universal Access** | `15`–`26`, `59`, `162`, `164`, `179`, `215`–`219`, `225`–`232` | Zoom (`alt + cmd - 8 / + / - / \`), Invert Colors (`ctrl + alt + cmd - 8`), Contrast (`ctrl + alt + cmd - , / .`), VoiceOver (`cmd - F5`), Accessibility Controls (`alt + cmd - F5`), Focus Following, Live Captions, Live Speech, Speak Selection / Pointer / Typing Feedback |

---

## 3. Globe (`fn`) Built-in macOS Shortcuts

Many Globe (`fn`) combinations are hardcoded in macOS rather than exposed in
`AppleSymbolicHotKeys`. On this Mac, **physical `ctrl` → `fn`** (Karabiner)
and bare Globe/fn tap is set to **Do Nothing** (`AppleFnUsageType = 0`).

| Shortcut | Stock macOS action | Status here |
|---|---|---|
| `fn` (tap alone) | Emoji / Input / Dictation | Disabled (`AppleFnUsageType = 0`) |
| `fn - a` | Move focus to the Dock | **Blocked** (`skhd/fn_hotkeys`) |
| `fn - c` | Open Control Center | Stock active (unused; comment in `skhd/fn_hotkeys`) |
| `fn - d` | Start Dictation | Overridden → `show_desktop` (`skhd/fn_hotkeys`) |
| `fn - e` | Character Viewer (Emoji & Symbols) | Overridden → `€` (`skhd/fn_hotkeys`) |
| `fn - f` | Toggle Native Fullscreen | **Active stock** (also sent by `ctrl + cmd - f` in TV) |
| `fn - h` | Show Desktop | **Blocked** (`skhd/fn_hotkeys`) |
| `fn - m` | Move focus to the Menu Bar | Overridden → `µ` (`skhd/fn_hotkeys`) |
| `fn - n` | Open Notification Center | Stock active (unused; comment in `skhd/fn_hotkeys`) |
| `fn - q` | Quick Note | Remapped to `hyper - n` (ID `190`); overridden → `@` (`skhd/fn_hotkeys`) |
| `fn - s` | Siri | **Blocked** (`skhd/fn_hotkeys`) |
| `fn + shift - a` | Show Launchpad | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `fn + ctrl - c` | Center window (Window Tiling) | **Active** (ID `238`, invoked by `ctrl - down` / `ctrl + alt - down` / `fn - k` / `fn + alt - k`) |
| `fn + ctrl - f` / `r` | Fill / Return to Previous Size | Disabled (IDs `237`, `239`) **and blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `fn - left / right / up / down` | Home / End / Page Up / Page Down | **Active stock** |
| `fn - backspace` | Forward Delete | **Active stock** (also sent by `ctrl - backspace`) |
| `fn - return` | (App-dependent) | Remapped to keypad Enter `0x4C` (Karabiner) → `yabai_debug` |

---

## 4. Text Fields & Cocoa Emacs Bindings (`StandardKeyBinding.dict`)

Defined in `/System/Library/Frameworks/AppKit.framework/Resources/StandardKeyBinding.dict`
for every native macOS text field (`NSTextView`, browsers, Notes, Spotlight, …).
Because `skhd` uses `.blacklist` for terminals (`iTerm2`, `Ghostty`, `Terminal`),
these `ctrl-*` shortcuts stay native inside terminals while `skhd` overrides
most of them everywhere else.

| Shortcut | AppKit `StandardKeyBinding.dict` action | Status outside `.blacklist` |
|---|---|---|
| `ctrl - a` | Move to beginning of paragraph (`moveToBeginningOfParagraph:`) | Overridden → `foobar2000` (`skhd/ctrl_hotkeys`) |
| `ctrl - b` | Move backward one character (`moveBackward:`) | Overridden → `thunderbird_start` (`skhd/ctrl_hotkeys`) |
| `ctrl - d` | Forward delete (`deleteForward:`) | Overridden → `mouse_dock` (`skhd/ctrl_hotkeys`) |
| `ctrl - e` | Move to end of paragraph (`moveToEndOfParagraph:`) | Overridden → `open_folder ~/Shelf` (`skhd/ctrl_hotkeys`) |
| `ctrl - f` | Move forward one character (`moveForward:`) | Overridden → `Firefox` (`skhd/ctrl_hotkeys`) |
| `ctrl - h` | Backward delete (`deleteBackward:`) | Overridden → `Helium` (`skhd/ctrl_hotkeys`) |
| `ctrl - i` / `j` / `k` / `l` | `k` = kill to end of paragraph; `l` = center selection | Overridden → arrow keys `↑ ← ↓ →` (Karabiner) |
| `ctrl - n` | Move down one line (`moveDown:`) | Overridden → `threema_start` (`skhd/ctrl_hotkeys`) |
| `ctrl - o` | Insert newline after cursor (`insertNewlineIgnoringFieldEditor:`) | Overridden → `OBS` (`skhd/ctrl_hotkeys`) |
| `ctrl - p` | Move up one line (`moveUp:`) | Overridden → `PDFgear` (`skhd/ctrl_hotkeys`) |
| `ctrl - t` | Transpose characters (`transpose:`) | Overridden → iTerm2 hotkey window (Karabiner) |
| `ctrl - v` | Page down (`pageDown:`) | Overridden → `VS Code` (`skhd/ctrl_hotkeys`) |
| `ctrl - y` | Yank killed text (`yank:`) | Overridden → Shottr fullscreen (`skhd/ctrl_hotkeys`) |
| `ctrl - up / down` | Scroll page up / down (`scrollPageUp:` / `scrollPageDown:`) | Overridden → window grid / built-in size (`skhd/window_space_…`) |
| `ctrl - left / right` | Move to left / right end of line | Overridden → left / right half (`skhd/window_space_…`) |
| `ctrl - tab` / `ctrl + shift - tab` | Focus next / previous key view (or browser tab) | **Active stock** |
| `ctrl + shift - a/b/e/f/n/p/v` | Same Emacs motions while extending selection | Mostly overridden by `ctrl + shift` tools in `skhd/ctrl_hotkeys` (`e`/`f`/`n` still free) |
| `ctrl - return` | Insert line break / contextual menu (ID `159`) | **Active stock** |
| `alt - left / right` (+ `shift`) | Move (or select) word left / right | **Active stock** |
| `alt - up / down` (+ `shift`) | Move (or select) to start / end of paragraph | **Active stock** |
| `alt - backspace` / `alt - delete` | Delete word left / right | **Active stock** (`alt - delete` emulated in `skhdrc`) |
| `cmd - left / right / up / down` (+ `shift`) | Line start/end, document start/end | **Active stock** |
| `cmd - backspace` / `cmd - delete` | Delete to start / end of line | **Active stock** (`cmd - delete` emulated in `skhdrc`) |
| `cmd - .` | Cancel operation (`cancelOperation:`, like Esc) | **Active stock** |
| `alt - esc` / `F5` | Text completion (`complete:`) | `alt - esc` overridden → built-in display brightness toggle (Karabiner) |

---

## 5. Global App Menu Bar Shortcuts (`AppKit` & `NSUserKeyEquivalents`)

### Blocked or overridden in `skhd`

| Shortcut | Stock AppKit action | Status here |
|---|---|---|
| `cmd - h` | Hide front app | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `alt + cmd - h` | Hide all other apps | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `cmd - m` | Minimize front window | Disabled (ID `233`) **and blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `alt + cmd - m` | Minimize all windows of front app | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `ctrl + cmd - f` | Toggle Native Fullscreen | **Active stock** (in TV: remapped to `fn - f` in `skhd/ctrl_hotkeys`) |
| `ctrl + cmd - space` | Character Viewer (Emoji & Symbols) | **Active stock** (kept) |
| `cmd - <` (US `` ` ``) | Cycle windows of front app | Remapped to `hyper - tab` (ID `27`, bound to `alt + cmd - tab`) |

### Standard active `cmd` shortcuts (kept everywhere)

- **App / Window / Tab:** `cmd - q` (Quit — also `ctrl + cmd - q`), `cmd - w` (Close — also `ctrl + cmd - w`), `alt + cmd - w` (Close All Windows), `cmd - n` (New Window), `cmd - t` (New Tab), `cmd - ,` (Settings), `shift + cmd - ?` (Help menu, ID `98`)
- **File:** `cmd - o` (Open), `cmd - s` (Save), `shift + cmd - s` (**Save As…**, custom global `NSUserKeyEquivalents`), `cmd - p` (Print)
- **Edit:** `cmd - z` (Undo), `shift + cmd - z` (Redo), `cmd - x / c / v` (Cut/Copy/Paste), `alt + shift + cmd - v` (Paste & Match Style), `cmd - a` (Select All)
- **Find & View:** `cmd - f` (Find — overridden in foobar2000), `cmd - g` / `shift + cmd - g` (Find Next / Prev), `cmd - e` (Use Selection for Find), `cmd - + / - / 0` (Zoom In / Out / Reset), `cmd - r` (Reload in browsers)
- **App-specific custom `NSUserKeyEquivalents`:** Notes `shift + cmd - x` (Strikethrough); Finder `cmd - left / right` (Back / Forward), `alt + cmd - n` (New Smart Folder)

---

## 6. Finder Stock Shortcuts

| Shortcut | Stock Finder action | Status here |
|---|---|---|
| `shift + alt + cmd - backspace` | Empty Trash without confirmation | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `alt + cmd - backspace` | Delete Immediately (bypass Trash) | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `cmd - y` | Quick Look (duplicate of `space`) | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `ctrl + shift + cmd - t` | Add selected item to Dock | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `ctrl + cmd - 5 / 6 / 7 / 8` | Arrange / Sort By | **Blocked** (`skhd/ctrl_hotkeys`) |
| `ctrl + cmd - t` | Add selected item to Sidebar | Overridden → `texmaker` (`skhd/ctrl_hotkeys`) |
| `alt + cmd - down` | — | Custom → open selected folders in new windows (`skhd/skhdrc`) |
| `cmd - d` | Duplicate | **Active stock** (kept on purpose) |
| `cmd - i` / `alt + cmd - i` | Get Info / Inspector | **Active stock** |
| `cmd - backspace` | Move to Trash | **Active stock** |
| `shift + cmd - backspace` | Empty Trash (with confirmation) | **Active stock** |
| `space` | Quick Look (with Folder Preview) | **Active stock** (+ `quicklook_mouse` yabai signal) |
| `return` | Rename selected item | **Active stock** |
| `cmd - o` / `cmd - down` / `cmd - up` | Open / Open folder / Enclosing folder | **Active stock** |
| `cmd - left / right` | Back / Forward (custom `NSUserKeyEquivalents`; stock `cmd - ü / +`) | **Active** |
| `alt + cmd - v` | Move items from clipboard (Cut-Paste) | **Active stock** |
| `shift + cmd - .` | Toggle hidden files (dotfiles) | **Active stock** |
| `cmd - 1 / 2 / 3 / 4` | Icon / List / Column / Gallery view | **Active stock** |
| `shift + cmd - n / g / a / d / h / o / u / i` | New Folder / Go to Folder / Apps / Desktop / Home / Documents / Utilities / iCloud | **Active stock** |

---

## 7. Hardware / Function-Row & Accessibility Shortcuts

| Shortcut | Where defined | Stock macOS action | Status here |
|---|---|---|---|
| `alt - F1 / F2` | Display / Karabiner | Open Display Settings (stock) | Overridden → fine brightness steps (Karabiner) |
| `alt - F10 / F11 / F12` | Audio / Karabiner | Open Sound Settings (stock) | Overridden → mute / fine volume steps (Karabiner) |
| `alt - F14 / F15` | Display (IDs `55`/`56`) | Open Display Settings (legacy brightness keys) | **Blocked** (`skhd/deactivation_of_stock_hotkeys`; note IDs `55`/`56` still have `fn + alt` enabled) |
| `shift + alt - brightness / volume` | macOS HID | Quarter-step fine brightness / volume | **Active stock** |
| `ctrl + alt + cmd - 8` (`0x1C`) | Universal Access (ID `21`) | Invert colors | Off in plist **and blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `ctrl + alt + cmd - , / .` (`0x2B` / `0x2F`) | Universal Access (IDs `26`/`25`) | Reduce / Increase contrast | Off in plist **and blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `ctrl + shift - F6` | Keyboard (focus panels) | Move focus to previous panel | **Blocked** (`skhd/deactivation_of_stock_hotkeys`) |
| `cmd - F5` / `alt + cmd - F5` | Universal Access (IDs `59`/`162`) | VoiceOver / Accessibility Shortcuts | Off in `macos/symbolichotkeys.plist` |
| `alt + cmd - 8 / + / - / \` | Universal Access (IDs `15`/`17`/`19`/`23`) | Screen Zoom controls | Off in `macos/symbolichotkeys.plist` |

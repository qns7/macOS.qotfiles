#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# macos/defaults.sh — my macOS settings, as one readable list.
#
#   macos/defaults.sh --check   compare this Mac with the list (changes nothing)
#   macos/defaults.sh --apply   write the list to this Mac (new Mac / reset)
#
# Every line is one setting: pref <domain> <key> <type> <value>   # what it does
# The values were read from my Mac, not copied from the internet. When I change
# a setting in System Settings, `ug` notices (it runs --check) and I update the
# line here.
#
# Keyboard shortcuts (System Settings › Keyboard › Shortcuts) are too many for
# lines: they live in macos/symbolichotkeys.plist, refreshed by `ug`.
#
# After --apply: Dock, Finder and the menu bar restart by themselves; log out
# and back in for keyboard, trackpad and the hidden menu bar. Accessibility
# lines need Full Disk Access for the terminal; if they fail, they're listed.
# ─────────────────────────────────────────────────────────────────────────────
set -uo pipefail

DIR="$HOME/.config/macos"
MODE="${1:-}"
case "$MODE" in
    --check|--apply) ;;
    *) sed -n '3,6p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac

if [[ "$MODE" == --apply ]]; then
    read -r -p "Write all settings from macos/defaults.sh to this Mac? [y/N] " answer
    [[ "$answer" == [yY] ]] || exit 1
fi

EXPECTED=$(mktemp -d)               # --check: the list is written here instead
trap 'rm -rf "$EXPECTED"' EXIT
FAILED=()
DOCK_DIFFERS=0                      # --check: set by dock_apps

# pref <domain> <key> <type> <value> — one setting. A domain written as
# currentHost:<domain> is stored per Mac (defaults -currentHost).
pref() {
    local domain=$1 key=$2
    shift 2
    if [[ "$MODE" == --check ]]; then
        defaults write "$EXPECTED/$domain.plist" "$key" "$@"
    elif [[ "$domain" == currentHost:* ]]; then
        defaults -currentHost write "${domain#currentHost:}" "$key" "$@" || FAILED+=("$domain $key")
    else
        defaults write "$domain" "$key" "$@" || FAILED+=("$domain $key")
    fi
}

# trackpad <key> <type> <value> — the built-in and the Bluetooth trackpad keep
# separate copies of each setting; this writes both.
trackpad() {
    pref com.apple.AppleMultitouchTrackpad "$@"
    pref com.apple.driver.AppleBluetoothMultitouch.trackpad "$@"
}

# dock_apps <app>… — the apps in the Dock. Dock entries carry data tied to one
# Mac, so they're compared by name and rebuilt from the app's path.
dock_apps() {
    if [[ "$MODE" == --check ]]; then
        local now
        now=$(defaults read com.apple.dock persistent-apps 2>/dev/null \
              | sed -n 's/.*"file-label" = "\{0,1\}\([^";]*\)"\{0,1\};/\1/p' | paste -sd ' ' -)
        if [[ "$now" != "$*" ]]; then
            echo "  com.apple.dock persistent-apps: this Mac = $now, list = $*"
            DOCK_DIFFERS=1
        fi
        return
    fi
    local tiles=() app path
    for app in "$@"; do
        for path in "/System/Applications/$app.app" "/Applications/$app.app"; do
            [[ -d "$path" ]] && tiles+=("<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://$path/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict></dict>") && break
        done
    done
    defaults write com.apple.dock persistent-apps -array "${tiles[@]}"
}

# ── Appearance ─────────────────────────────────────────────────────────────────
pref NSGlobalDomain AppleInterfaceStyle -string Dark                           # dark mode
pref NSGlobalDomain AppleAccentColor -int 1                                    # accent colour: orange
pref NSGlobalDomain AppleHighlightColor -string '1.000000 0.874510 0.701961 Orange' # text highlight colour: orange
pref NSGlobalDomain AppleReduceDesktopTinting -bool true                       # no wallpaper tint in windows
pref NSGlobalDomain AppleFontSmoothing -int 0                                  # no font smoothing (crisper text)
pref NSGlobalDomain AppleShowScrollBars -string Always                         # scroll bars: always visible
pref NSGlobalDomain AppleScrollerPagingBehavior -bool true                     # click in the scroll bar jumps to that spot
pref com.apple.universalaccess reduceMotion -bool true                         # Accessibility: reduce motion
pref com.apple.universalaccess reduceTransparency -bool true                   # Accessibility: reduce transparency
pref com.apple.universalaccess differentiateWithoutColor -bool true            # Accessibility: differentiate without colour
pref com.apple.universalaccess showToolbarButtonShapes -bool true              # Accessibility: show toolbar button shapes
pref com.apple.universalaccess mouseDriverCursorSize -float 2.1                # Accessibility: a slightly bigger pointer

# ── Menu bar & clock ───────────────────────────────────────────────────────────
# SketchyBar replaces the menu bar, so the real one stays hidden.
pref NSGlobalDomain _HIHideMenuBar -bool true                                  # hide the menu bar
pref com.apple.controlcenter AutoHideMenuBarOption -int 0                      # …always (0 = always)
pref NSGlobalDomain AppleMenuBarVisibleInFullscreen -bool false                # …also in full screen
pref NSGlobalDomain AppleMenuBarFontSize -string large                         # menu bar text: large
pref NSGlobalDomain SLSMenuBarUseBlurredAppearance -bool true                  # menu bar: blurred background
pref com.apple.TextInputMenu visible -bool false                               # no input-source menu
pref com.apple.menuextra.clock IsAnalog -bool false                            # clock: digital
pref com.apple.menuextra.clock ShowSeconds -bool true                          # …with seconds
pref com.apple.menuextra.clock ShowDate -int 2                                 # …without date (2 = never)
pref com.apple.menuextra.clock ShowDayOfWeek -bool false                       # …without weekday
pref com.apple.menuextra.clock ShowAMPM -bool true                             # …(24 h format, so this has no effect)
pref com.apple.menuextra.clock FlashDateSeparators -bool false                 # …no blinking colon
pref NSGlobalDomain AppleICUTimeFormatStrings -dict 1 HH:mm:ss                 # 24 h time with seconds everywhere
pref NSGlobalDomain SuppressPrivacyIndicatorOnExternalDisplays -bool true      # no mic/camera dot on external displays

# ── Windows ────────────────────────────────────────────────────────────────────
pref NSGlobalDomain AppleActionOnDoubleClick -string Fill                      # double-click a title bar: fill the screen
pref NSGlobalDomain AppleMiniaturizeOnDoubleClick -bool false                  # …not minimise
pref NSGlobalDomain NSZoomButtonMenuHoverTimeout -float 3600                   # green button hover menu: 1 h delay (click opens via traffic_guard)
pref NSGlobalDomain AppleWindowTabbingMode -string manual                      # open documents in tabs: only when asked
pref NSGlobalDomain NSQuitAlwaysKeepsWindows -bool true                        # reopen an app's windows when it starts again
pref NSGlobalDomain NSCloseAlwaysConfirmsChanges -bool true                    # ask to keep changes when closing documents
pref NSGlobalDomain NSRecentDocumentsLimit -string 7                           # recent items: 7
pref NSGlobalDomain NSNavRecentPlacesLimit -int 7                              # recent places in open/save dialogs: 7
pref NSGlobalDomain QLPanelAnimationDuration -float 0                          # Quick Look opens without animation
pref NSGlobalDomain NSInitialToolTipDelay -string 500                          # tooltips after 0.5 s
pref NSGlobalDomain NSToolTipsFontSize -int 12                                 # tooltip text size
pref NSGlobalDomain CGDisableCursorLocationMagnification -bool true            # shaking the mouse doesn't enlarge the pointer
pref com.apple.loginwindow TALLogoutSavesState -bool false                     # don't reopen windows after a restart

# ── Window manager (yabai does the tiling) ─────────────────────────────────────
# Stage Manager and macOS tiling are off, so they don't fight yabai.
pref com.apple.WindowManager GloballyEnabled -bool false                       # Stage Manager: off
pref com.apple.WindowManager EnableStandardClickToShowDesktop -bool false      # clicking the wallpaper doesn't reveal the desktop
pref com.apple.WindowManager EnableTilingByEdgeDrag -bool false                # no tiling by dragging to a screen edge
pref com.apple.WindowManager EnableTopTilingByEdgeDrag -bool false             # …nor to the top edge
pref com.apple.WindowManager EnableTilingOptionAccelerator -bool false         # …nor with the option key
pref com.apple.WindowManager EnableTiledWindowMargins -bool false              # no margins between tiled windows
pref com.apple.WindowManager AppWindowGroupingBehavior -int 1                  # Stage Manager: all windows of an app at once
pref com.apple.WindowManager AutoHide -bool true                               # Stage Manager: hide recent apps
pref com.apple.WindowManager HideDesktop -bool true                            # Stage Manager: hide desktop items
pref com.apple.WindowManager StageManagerHideWidgets -bool true                # Stage Manager: hide widgets
pref com.apple.WindowManager StandardHideWidgets -bool false                   # desktop: show widgets
pref com.apple.WindowManager StandardHideDesktopIcons -bool false              # desktop: show icons

# ── Spaces & Mission Control ───────────────────────────────────────────────────
# yabai needs 'Displays have separate Spaces' (spans-displays = false).
pref com.apple.spaces spans-displays -bool false                               # displays have separate Spaces
pref com.apple.dock mru-spaces -bool false                                     # don't rearrange Spaces by recent use
pref NSGlobalDomain AppleSpacesSwitchOnActivate -bool true                     # switching to an app jumps to its Space
pref com.apple.spaces app-bindings -dict cc.ffitch.shottr AllSpaces com.googlecode.iterm2 AllSpaces # Shottr and iTerm2 appear on all Spaces
pref com.apple.dock expose-group-apps -bool true                               # Mission Control groups windows by app
pref com.apple.dock expose-animation-duration -float 0                         # Mission Control without animation
pref com.apple.dock enterMissionControlByTopWindowDrag -bool true              # drag a window to the top: Mission Control
pref com.apple.dock wvous-bl-corner -int 4                                     # hot corner bottom left: desktop (4) …
pref com.apple.dock wvous-bl-modifier -int 262144                              # …only with ctrl held
pref com.apple.dock wvous-br-corner -int 1                                     # other hot corners: none (1)
pref com.apple.dock wvous-br-modifier -int 0
pref com.apple.dock wvous-tl-corner -int 1
pref com.apple.dock wvous-tl-modifier -int 0
pref com.apple.dock wvous-tr-corner -int 1
pref com.apple.dock wvous-tr-modifier -int 0

# ── Dock ───────────────────────────────────────────────────────────────────────
# Hidden on the left, appears instantly; Launchpad without animations.
pref com.apple.dock orientation -string left                                   # on the left
pref com.apple.dock autohide -bool true                                        # hide automatically
pref com.apple.dock autohide-delay -float 0                                    # …and show it without delay
pref com.apple.dock autohide-time-modifier -int 0                              # …and without animation
pref com.apple.dock tilesize -int 49                                           # icon size
pref com.apple.dock size-immutable -bool true                                  # lock the icon size
pref com.apple.dock magnification -bool false                                  # no magnification
pref com.apple.dock largesize -float 16                                        # (magnified size, unused)
pref com.apple.dock mineffect -string scale                                    # minimise effect: scale
pref com.apple.dock minimize-to-application -bool true                         # minimise into the app's icon
pref com.apple.dock launchanim -bool false                                     # no bouncing on launch
pref com.apple.dock show-process-indicators -bool false                        # no dots under running apps
pref com.apple.dock show-recents -bool false                                   # no recent apps
pref com.apple.dock showhidden -bool true                                      # hidden apps look dimmed
pref com.apple.dock mouse-over-hilite-stack -bool true                         # highlight items in stacks
pref com.apple.dock persistent-others -array                                   # no folders or stacks
dock_apps Clock                                                                # the only app kept in the Dock
pref com.apple.dock springboard-show-duration -float 0                         # Launchpad: no animations
pref com.apple.dock springboard-hide-duration -float 0
pref com.apple.dock springboard-page-duration -float 0

# ── Keyboard & text ────────────────────────────────────────────────────────────
# Fast key repeat, F-keys as F-keys, no auto-correction anywhere.
pref NSGlobalDomain KeyRepeat -float 2                                         # key repeat: fast (lower = faster)
pref NSGlobalDomain InitialKeyRepeat -float 15                                 # delay until repeat: short
pref NSGlobalDomain com.apple.keyboard.fnState -bool true                      # F1–F12 are standard function keys
pref com.apple.HIToolbox AppleFnUsageType -int 0                               # the fn/globe key does nothing on its own
pref NSGlobalDomain AppleKeyboardUIMode -int 2                                 # tab moves through all controls
pref NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false               # no auto-capitalisation
pref NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false             # no smart dashes
pref NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false           # no period on double space
pref NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false            # no smart quotes
pref NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false           # no auto-correct
pref NSGlobalDomain NSAutomaticTextCompletionEnabled -bool false               # no text completion
pref NSGlobalDomain WebAutomaticSpellingCorrectionEnabled -bool false          # …also not on web pages
# ("\"" is how defaults spells a lone " character)
pref NSGlobalDomain NSUserQuotesArray -array '"\""' '"\""' "'" "'"             # quotes: straight " and '
pref NSGlobalDomain KB_DoubleQuoteOption -string '"abc"'                       # (how System Settings shows it)
pref NSGlobalDomain KB_SingleQuoteOption -string "'abc'"
# shellcheck disable=SC2016   # '@$s' is literal: @ = cmd, $ = shift
pref NSGlobalDomain NSUserKeyEquivalents -dict 'Save As...' '@$s'              # menu shortcut everywhere: Save As… = cmd shift S
pref com.apple.finder NSUserKeyEquivalents -dict Back '@←' Forward '@→' 'New Smart Folder' '@~n' # Finder: Back / Forward = cmd ←/→, New Smart Folder = cmd alt N
pref NSGlobalDomain NSPreferredWebServices '{ NSWebServicesProviderWebSearch = { NSDefaultDisplayName = DuckDuckGo; NSProviderIdentifier = com.duckduckgo; }; }' # 'Search with …' uses DuckDuckGo

# ── Mouse & trackpad ───────────────────────────────────────────────────────────
# Pointer without acceleration (as LinearMouse does it), natural scrolling.
pref NSGlobalDomain com.apple.mouse.linear -bool true                          # no pointer acceleration
pref NSGlobalDomain com.apple.mouse.scaling -float 3                           # pointer speed
pref NSGlobalDomain com.apple.scrollwheel.scaling -float 1.7                   # scroll speed
pref NSGlobalDomain com.apple.swipescrolldirection -bool true                  # natural scrolling
pref NSGlobalDomain AppleEnableSwipeNavigateWithScrolls -bool false            # no back/forward by swiping
pref currentHost:NSGlobalDomain com.apple.mouse.tapBehavior -int 1             # trackpad: tap to click (per Mac)
trackpad Clicking -bool true                                                   # trackpad: tap to click
trackpad TrackpadRightClick -bool true                                         # …two-finger secondary click
trackpad TrackpadCornerSecondaryClick -int 0                                   # …not in a corner
trackpad Dragging -bool false                                                  # …no tap-and-drag
trackpad DragLock -int 0
trackpad TrackpadThreeFingerDrag -bool false                                   # …no three-finger drag
trackpad TrackpadThreeFingerTapGesture -int 0                                  # …three-finger tap: nothing
trackpad TrackpadThreeFingerHorizSwipeGesture -int 0                           # …three-finger swipe sideways: nothing (yabai switches Spaces)
trackpad TrackpadFourFingerHorizSwipeGesture -int 0                            # …four-finger swipe sideways: nothing
trackpad TrackpadThreeFingerVertSwipeGesture -int 2                            # …three/four fingers up: Mission Control
trackpad TrackpadFourFingerVertSwipeGesture -int 2
trackpad TrackpadFourFingerPinchGesture -int 0                                 # …no Launchpad pinch
trackpad TrackpadFiveFingerPinchGesture -int 0
trackpad TrackpadTwoFingerFromRightEdgeSwipeGesture -int 0                     # …no Notification Center swipe
trackpad TrackpadTwoFingerDoubleTapGesture -int 1                              # …smart zoom
trackpad TrackpadPinch -int 1                                                  # …pinch to zoom
trackpad TrackpadRotate -int 1                                                 # …rotate
trackpad TrackpadHandResting -bool true
pref com.apple.AppleMultitouchTrackpad ForceSuppressed -bool true              # …Force Click off
pref com.apple.AppleMultitouchTrackpad FirstClickThreshold -int 0              # …light click pressure
pref com.apple.AppleMultitouchTrackpad SecondClickThreshold -int 0
pref com.apple.AppleMultitouchTrackpad ActuateDetents -int 0                   # …no haptic detents
pref com.apple.AppleMultitouchMouse MouseButtonMode -string OneButton          # Magic Mouse: one button (MiddleClick adds the others)
pref com.apple.AppleMultitouchMouse MouseTwoFingerHorizSwipeGesture -int 2     # …two-finger swipe: switch full-screen apps
pref com.apple.AppleMultitouchMouse MouseTwoFingerDoubleTapGesture -int 3      # …two-finger double tap: Mission Control
pref com.apple.AppleMultitouchMouse MouseOneFingerDoubleTapGesture -int 0      # …no smart zoom
pref com.apple.universalaccess closeViewScrollWheelToggle -bool true           # zoom with ctrl + scroll
pref com.apple.universalaccess closeViewScrollWheelModifiersInt -int 262144    # …(262144 = ctrl)

# ── Sound ──────────────────────────────────────────────────────────────────────
pref NSGlobalDomain com.apple.sound.beep.volume -float 0                       # alert volume: silent
pref NSGlobalDomain com.apple.sound.beep.sound -string /System/Library/Sounds/Tink.aiff # alert sound: Tink
pref NSGlobalDomain com.apple.sound.uiaudio.enabled -int 0                     # no UI sound effects

# ── Finder ─────────────────────────────────────────────────────────────────────
# List view, hidden files visible, new windows open ~/Shelf.
pref com.apple.finder FXPreferredViewStyle -string Nlsv                        # list view (Nlsv)
pref com.apple.finder _FXSortFoldersFirst -bool true                           # folders first
pref com.apple.finder _FXEnableColumnAutoSizing -bool true                     # columns size themselves
pref com.apple.finder FXPreferredGroupBy -string None                          # no grouping
pref com.apple.finder FXArrangeGroupViewBy -string Name
pref com.apple.finder AppleShowAllFiles -bool true                             # show hidden files
pref NSGlobalDomain AppleShowAllExtensions -bool true                          # show all file extensions
pref com.apple.finder ShowPathbar -bool true                                   # path bar
pref com.apple.finder ShowStatusBar -bool true                                 # status bar
pref com.apple.finder ShowPreviewPane -bool false                              # no preview pane
pref com.apple.finder ShowRecentTags -bool false                               # no recent tags in the sidebar
pref com.apple.finder NewWindowTarget -string PfLo                             # new windows open a folder (PfLo) …
pref com.apple.finder NewWindowTargetPath -string "file://$HOME/Shelf/"        # …~/Shelf
pref com.apple.finder FinderSpawnTab -bool false                               # open folders in new windows, not tabs
pref com.apple.finder FXDefaultSearchScope -string SCcf                        # search the current folder (SCcf)
pref com.apple.finder AnimateWindowZoom -bool false                            # no window animations
pref com.apple.finder QLHidePanelOnDeactivate -bool true                       # Quick Look closes when Finder loses focus
pref com.apple.finder CreateDesktop -bool true                                 # show desktop icons
pref com.apple.finder ShowHardDrivesOnDesktop -bool false                      # …but no disks on the desktop
pref com.apple.finder ShowExternalHardDrivesOnDesktop -bool false
pref com.apple.finder ShowRemovableMediaOnDesktop -bool false
pref com.apple.finder ShowMountedServersOnDesktop -bool false
pref com.apple.desktopservices DSDontWriteNetworkStores -bool true             # no .DS_Store files on network drives

# ── Screenshots ────────────────────────────────────────────────────────────────
# macOS screenshots (Shottr does most of them) go to the Screenshots volume.
pref com.apple.screencapture location -string /Volumes/Screenshots             # save to /Volumes/Screenshots
pref com.apple.screencapture target -string file                               # as a file
pref com.apple.screencapture type -string jpg                                  # as JPG
pref com.apple.screencapture disable-shadow -bool true                         # no window shadow
pref com.apple.screencapture showsCursor -bool true                            # include the pointer

# ── Apps ───────────────────────────────────────────────────────────────────────
pref com.apple.ActivityMonitor UpdatePeriod -int 1                             # Activity Monitor: update every second (1) …
pref com.apple.ActivityMonitor ShowCategory -int 100                           # …all processes (100)
pref NSGlobalDomain PKOrderManagementDisabled -bool true                       # Wallet: no order tracking



# ── Keyboard shortcuts ──────────────────────────────────────────────────────
# System Settings › Keyboard › Shortcuts: most are switched off, because skhd
# and Karabiner own those keys.
SHORTCUTS="$DIR/symbolichotkeys.plist"

# ── done: compare (--check) or reload (--apply) ─────────────────────────────
if [[ "$MODE" == --check ]]; then
    defaults export com.apple.symbolichotkeys "$EXPECTED/.shortcuts_now.plist"
    python3 - "$EXPECTED" "$SHORTCUTS" <<'PY'
import glob, os, plistlib, subprocess, sys
expected, shortcuts = sys.argv[1:]
def export(domain):
    host = domain.startswith('currentHost:')
    cmd = ['defaults'] + (['-currentHost'] if host else []) + ['export', domain.split(':', 1)[-1] if host else domain, '-']
    out = subprocess.run(cmd, capture_output=True).stdout
    return plistlib.loads(out) if out else {}
def same(a, b):          # numbers: rounding noise (1.7 vs 1.7000000476837158) is equal
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return abs(a - b) <= 1e-6 * max(1, abs(a), abs(b))
    if isinstance(a, dict) and isinstance(b, dict):
        return a.keys() == b.keys() and all(same(a[k], b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    return a == b
differences = 0
for f in sorted(glob.glob(expected + '/*.plist')):
    domain = os.path.basename(f)[:-len('.plist')]
    want, now = plistlib.load(open(f, 'rb')), export(domain)
    for key, value in want.items():
        if not same(now.get(key, '(not set)'), value):
            differences += 1
            print(f'  {domain} {key}: this Mac = {now.get(key, "(not set)")!r}, list = {value!r}')
if not same(plistlib.load(open(shortcuts, 'rb')), plistlib.load(open(expected + '/.shortcuts_now.plist', 'rb'))):
    differences += 1
    print('  keyboard shortcuts differ from macos/symbolichotkeys.plist (ug refreshes it)')
sys.exit(1 if differences else 0)
PY
    status=$?
    (( DOCK_DIFFERS )) && status=1
    (( status == 0 )) && echo "macOS settings: this Mac matches macos/defaults.sh"
    exit "$status"
fi

defaults import com.apple.symbolichotkeys "$SHORTCUTS"
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
killall Dock Finder SystemUIServer ControlCenter 2>/dev/null

if (( ${#FAILED[@]} )); then
    echo "Not written (Accessibility needs Full Disk Access for the terminal):"
    printf '  %s\n' "${FAILED[@]}"
fi
echo "Done. Log out and back in for keyboard, trackpad and menu bar settings."

#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# install.sh — put this setup in place on a Mac. Safe to run again any time.
#
# The repo (~/.config) is the single source of truth: files that apps expect
# somewhere else are SYMLINKED from there to here, so editing either path
# edits the repo. Anything already in the way is moved to
# ~/.dotfiles-backup/<timestamp>/ first — nothing is deleted.
#
# Expects the repo to be cloned to ~/.config (skhd, yabai, sketchybar,
# karabiner, linearmouse, btop and ghostty read their configs from there
# directly).
#
# It doesn't change any settings. On a new Mac, that's two separate steps,
# printed at the end: macos/defaults.sh --apply and app_settings restore all.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
BACKUP="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# link <path in repo> <where it should appear>
link() {
    local src="$REPO/$1" dst="$2"
    [[ -L "$dst" && "$(readlink "$dst")" == "$src" ]] && return   # already linked
    if [[ -e "$dst" || -L "$dst" ]]; then
        mkdir -p "$BACKUP"
        mv "$dst" "$BACKUP/"
        echo "  backed up  $dst"
    fi
    mkdir -p "$(dirname "$dst")"
    ln -s "$src" "$dst"
    echo "  linked     $dst"
}

# the secret scan first, so it is active even if a later step fails
echo "git"
git -C "$REPO" config core.hooksPath githooks
echo "  pre-commit secret scan active"

echo "shell"
link zsh_configs/.zshrc            "$HOME/.zshrc"
link zsh_configs/.zprofile         "$HOME/.zprofile"
link zsh_configs/.pydoro.ini       "$HOME/.pydoro.ini"

echo "scripts"
for script in "$REPO"/bin_scripts/*; do
    [[ -f "$script" ]] || continue   # skip ignored caches like __pycache__/
    name="$(basename "$script")"
    case "$name" in
        tmix-*) link "bin_scripts/$name" "$HOME/.local/bin/$name" ;;   # called by Karabiner / launchd
        *)      link "bin_scripts/$name" "$HOME/bin/$name" ;;
    esac
done

# The Command Line Tools: /usr/bin/clang and swiftc exist without them too
# (they only offer to install them), so ask xcode-select instead.
HAS_CLT=0
xcode-select -p > /dev/null 2>&1 && HAS_CLT=1

echo "swift tools (sources; built here if missing or source content changed)"
build_swift() {
    local rel="$1" bin="$2" name tmpdir tmp src_hash stamp need_build=0
    name="$(basename "$bin")"
    stamp="$bin.sha256"
    link "$rel" "$bin.swift"
    # Track source content hash instead of mtime alone: git checkout / pull
    # bumps .swift mtimes without changing content, which would otherwise
    # rebuild display_watcher or traffic_guard, change their ad-hoc CDHash,
    # and break Accessibility.
    src_hash=$(shasum -a 256 "$bin.swift" | awk '{print $1}')
    if [[ ! -x "$bin" ]]; then
        need_build=1
    elif [[ -f "$stamp" ]]; then
        [[ "$(cat "$stamp" 2>/dev/null)" != "$src_hash" ]] && need_build=1
    elif [[ "$bin.swift" -nt "$bin" ]]; then
        need_build=1
    else
        printf '%s\n' "$src_hash" > "$stamp"
    fi
    if (( need_build )); then
        tmpdir=$(mktemp -d "$(dirname "$bin")/.build.XXXXXX")
        tmp="$tmpdir/$name"
        if (( HAS_CLT )) && swiftc -O "$bin.swift" -o "$tmp" \
            && codesign --force --sign - --identifier "com.q.$name" "$tmp" 2>/dev/null \
            && mv -f "$tmp" "$bin"; then
            rmdir "$tmpdir" 2>/dev/null || true
            printf '%s\n' "$src_hash" > "$stamp"
            echo "  built      $bin"
            if [[ "$name" == "display_watcher" || "$name" == "traffic_guard" ]]; then
                echo "  note: remove (-) and re-add (+) $name in Privacy & Security -> Accessibility (ad-hoc rebuild changes its CDHash; toggling alone keeps the old hash)"
            fi
        else
            rm -rf "$tmpdir"
            echo "  NOT BUILT  $bin — needs swiftc (xcode-select --install)"
        fi
    fi
}
# click_kb (sketchybar) runs capslock_off; com.q.display_watcher + custom_wake run display_watcher;
# cliclick_focus / lib/common.sh run mouse_guard; ai_usage opens ai_panel for the C:1:2:3:G dropdown;
# com.q.traffic_guard runs traffic_guard to swallow yellow/green traffic-light clicks
build_swift tools/capslock_off/capslock_off.swift       "$HOME/Developer/APPS/capslock_off/capslock_off"
build_swift tools/display_watcher/display_watcher.swift "$HOME/Developer/APPS/display_watcher/display_watcher"
build_swift tools/mouse_guard/mouse_guard.swift         "$HOME/Developer/APPS/mouse_guard/mouse_guard"
build_swift tools/ai_panel/ai_panel.swift               "$HOME/Developer/APPS/ai_panel/ai_panel"
build_swift tools/traffic_guard/traffic_guard.swift     "$HOME/Developer/APPS/traffic_guard/traffic_guard"
if [[ -x "$HOME/Developer/APPS/display_watcher/display_watcher" ]]; then
    mkdir -p "$HOME/bin"
    ln -sfn "$HOME/Developer/APPS/display_watcher/display_watcher" "$HOME/bin/display_watcher"
fi
if [[ -x "$HOME/Developer/APPS/mouse_guard/mouse_guard" ]]; then
    mkdir -p "$HOME/bin"
    ln -sfn "$HOME/Developer/APPS/mouse_guard/mouse_guard" "$HOME/bin/mouse_guard"
fi
if [[ -x "$HOME/Developer/APPS/ai_panel/ai_panel" ]]; then
    mkdir -p "$HOME/bin"
    ln -sfn "$HOME/Developer/APPS/ai_panel/ai_panel" "$HOME/bin/ai_panel"
fi
if [[ -x "$HOME/Developer/APPS/traffic_guard/traffic_guard" ]]; then
    mkdir -p "$HOME/bin"
    ln -sfn "$HOME/Developer/APPS/traffic_guard/traffic_guard" "$HOME/bin/traffic_guard"
fi

echo "DeskLight.app (built with the Command Line Tools if missing or source content changed)"
DESKLIGHT_DIR="$HOME/Developer/APPS/DeskLight"
DESKLIGHT_BIN="$DESKLIGHT_DIR/DeskLight.app/Contents/MacOS/DeskLight"
DESKLIGHT_STAMP="$DESKLIGHT_DIR/DeskLight.sha256"
DESKLIGHT_HASH=$(shasum -a 256 \
    "$REPO/tools/DeskLight/DeskLight.swift" \
    "$REPO/tools/DeskLight/Info.plist" \
    "$REPO/tools/DeskLight/build.sh" | shasum -a 256 | awk '{print $1}')
DESKLIGHT_NEED=0
if [[ ! -x "$DESKLIGHT_BIN" ]]; then
    DESKLIGHT_NEED=1
elif [[ -f "$DESKLIGHT_STAMP" ]]; then
    [[ "$(cat "$DESKLIGHT_STAMP" 2>/dev/null)" != "$DESKLIGHT_HASH" ]] && DESKLIGHT_NEED=1
elif [[ "$REPO/tools/DeskLight/DeskLight.swift" -nt "$DESKLIGHT_BIN" \
     || "$REPO/tools/DeskLight/Info.plist" -nt "$DESKLIGHT_BIN" \
     || "$REPO/tools/DeskLight/build.sh" -nt "$DESKLIGHT_BIN" ]]; then
    DESKLIGHT_NEED=1
else
    printf '%s\n' "$DESKLIGHT_HASH" > "$DESKLIGHT_STAMP"
fi
if (( DESKLIGHT_NEED )); then
    if (( HAS_CLT )) && "$REPO/tools/DeskLight/build.sh" "$DESKLIGHT_DIR"; then
        printf '%s\n' "$DESKLIGHT_HASH" > "$DESKLIGHT_STAMP"
    else
        echo "  NOT BUILT  DeskLight.app — needs swiftc (xcode-select --install)"
    fi
fi
if [[ -x "$DESKLIGHT_BIN" ]]; then
    mkdir -p "$HOME/bin"
    ln -sfn "$DESKLIGHT_BIN" "$HOME/bin/DeskLight"
fi

echo "DragScroll (built with the Command Line Tools if it isn't in /Applications)"
if [[ ! -x /Applications/DragScroll.app/Contents/MacOS/DragScroll ]]; then
    if (( HAS_CLT )) && "$REPO/tools/DragScroll/build.sh" /Applications; then
        echo "  then: grant it Accessibility access and add it to the Login Items"
    else
        echo "  NOT BUILT  — needs the Command Line Tools (xcode-select --install)"
    fi
fi

echo "launch agents (copied: launchd wants real files and doesn't know \$HOME)"
# The repo copies contain full paths like /Users/<name>/bin/…; on another
# account they are adapted to this account's home folder while copying.
adapt_home() { sed "s#/Users/[^/]*/#$HOME/#g" "$1"; }
mkdir -p "$HOME/Library/LaunchAgents"   # a new account doesn't have it yet
for plist in "$REPO"/launchagents/*.plist; do
    dst="$HOME/Library/LaunchAgents/$(basename "$plist")"
    if [[ ! -e "$dst" ]]; then
        adapt_home "$plist" > "$dst"
        launchctl bootstrap "gui/$(id -u)" "$dst"
        echo "  installed  $dst"
    elif ! cmp -s <(adapt_home "$plist") "$dst"; then
        echo "  DIFFERS    $dst — left alone, compare by hand"
    fi
done

[[ -d "$BACKUP" ]] && echo "Replaced files are in $BACKUP"
echo "Done. On a new Mac, next:"
echo "  brew bundle --file=$REPO/Brewfile    # apps and tools"
echo "  $REPO/macos/defaults.sh --apply       # macOS settings"
echo "  app_settings restore all              # app settings (quit the apps first)"

# ─────────────────────────────────────────────────────────────────────────────
# ~/.zprofile — login shells: environment and PATH. Runs before ~/.zshrc.
# This file is a link into ~/.config/zsh_configs/.
# ─────────────────────────────────────────────────────────────────────────────

# Homebrew (sets PATH, MANPATH, … for /opt/homebrew)
eval "$(/opt/homebrew/bin/brew shellenv)"

# own scripts first
export PATH="$HOME/bin:$PATH"

export HOMEBREW_INSTALL_BADGE="🐧"
export HOMEBREW_CASK_OPTS="--no-quarantine"   # casks open without the "downloaded from the internet" check

# /usr/local/bin (brightness, …) and Homebrew ahead of the system tools
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

clear

# pipx
export PATH="$PATH:/Users/q/.local/bin"

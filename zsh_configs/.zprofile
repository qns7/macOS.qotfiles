# ─────────────────────────────────────────────────────────────────────────────
# ~/.zprofile — login shells: environment and PATH. Runs before ~/.zshrc.
# This file is a link into ~/.config/zsh_configs/.
# ─────────────────────────────────────────────────────────────────────────────

# Homebrew (sets PATH, MANPATH, … for /opt/homebrew)
eval "$(/opt/homebrew/bin/brew shellenv)"

# own scripts ahead of the system tools (Homebrew and /usr/local/bin are put
# in front of them below — on purpose: ~/bin holds MiKTeX's fc-* links, which
# must not shadow Homebrew's fontconfig)
export PATH="$HOME/bin:$PATH"

export HOMEBREW_INSTALL_BADGE="🐧"
export HOMEBREW_CASK_OPTS="--no-quarantine"   # casks open without the "downloaded from the internet" check
export HOMEBREW_NO_ASK=1                      # skip Homebrew's default [y/n] confirmation prompts (use --ask when wanted)

# /usr/local/bin (brightness, …) and Homebrew ahead of the system tools
export PATH="/usr/local/bin:/opt/homebrew/bin:$PATH"

[[ -o interactive && -t 1 ]] && clear   # not in ssh / IDE / script login shells

# pipx
export PATH="$PATH:$HOME/.local/bin"

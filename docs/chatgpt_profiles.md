# ChatGPT / Codex Dual-Account Profiles

Run two independently authenticated accounts in the unified macOS
`/Applications/ChatGPT.app` (`com.openai.codex`) — side by side or via
one-key switching — without modifying the app bundle, without storing
passwords in custom scripts, and without disturbing existing local Codex
projects and sessions.

## How it works

The unified ChatGPT/Codex desktop app consists of two coupled layers:

1. **UI / browser shell ("Owl" / Chromium + Electron):** stores cookies,
   IndexedDB, and web storage in a Chromium user-data directory (encrypted via
   `ChatGPT Safe Storage` in Apple's macOS Data Protection Keychain).
2. **Codex backend (`codex app-server`):** stores local projects, threads,
   SQLite databases, config, and OAuth credentials under `CODEX_HOME`.

`bin_scripts/chatgpt_switch` uses OpenAI's own built-in isolation variables
(`CODEX_HOME`, `CODEX_ELECTRON_USER_DATA_PATH`, and Chromium's
`--user-data-dir`) to run Profile 2 cleanly alongside Profile 1:

| Profile | `CODEX_HOME` | Chromium / Electron `userData` | Notes |
|---|---|---|---|
| **Primary** (default) | `~/.codex` | `~/Library/Application Support/Codex` | Untouched stock location; keeps all existing local Codex projects & sessions |
| **Secondary** | `~/.codex-secondary` | `~/Library/Application Support/Codex-Profiles/secondary/user-data` | Completely isolated auth, cookies, local threads, and config |

State kept outside this public repo (`~/Library/Application Support/Codex-Profiles/`):

- `active` — plain text (`primary` or `secondary`), tracks the last-active profile for `ctrl - 1`.
- `mode` — plain text (`concurrent` or `single`, default `concurrent`), toggled via `ctrl + shift + alt - s`.
- `labels` *(optional)* — friendly display names shown in the floating HUD pill (see below).

## Authentication & Keychain security

- **No passwords or tokens are stored by our scripts.** You sign into each
  profile once via ChatGPT's normal login flow.
- Profile 2's `~/.codex-secondary/config.toml` sets:
  ```toml
  cli_auth_credentials_store = "keyring"

  [features]
  secret_auth_storage = true
  ```
  This instructs OpenAI's signed `CodexCLI.app` to store Codex OAuth tokens
  encrypted in `~/.codex-secondary/secrets/codex_auth.age` with its passphrase
  in **macOS Keychain** (`service = "codex"`, `account = "secrets|<sha256>"`)
  instead of a plaintext `auth.json`. Because `CodexCLI` SHA-256 hashes
  `realpath(CODEX_HOME)` to compute the Keychain account ID, Profile 1 and
  Profile 2 get two completely separate Keychain entries with zero collision.
- Chromium cookies/storage in each profile's `user-data` directory are
  automatically encrypted with `ChatGPT Safe Storage` in macOS Data
  Protection Keychain.

## Hotkeys

Defined in `skhd/ctrl_hotkeys`:

| Hotkey | Where | Action |
|---|---|---|
| `ctrl - 1` | anywhere | Focus the **last-active** ChatGPT profile (if both are running); focus the running one (if only one is open); or on a cold start, launch **both** profiles focusing the last-active one (`concurrent` mode) / launch only the last-active profile (`single` mode) |
| `ctrl + shift + cmd - s` | in `ChatGPT` | Switch to the other ChatGPT profile (instant focus in `concurrent` mode; clean quit + relaunch in `single` mode) |
| `ctrl + shift + alt - s` | in `ChatGPT` | Toggle **concurrent ↔ single** mode immediately (`concurrent → single` keeps the front window and cleanly quits the other; `single → concurrent` launches the second instance right away) |
| `ctrl + cmd - q` | in `ChatGPT` | Gracefully quit **all** running ChatGPT instances (`NSRunningApplication.terminate()`) and remember the frontmost profile for the next `ctrl - 1` |
| `ctrl + alt - q` | in `ChatGPT` | Gracefully quit **only the frontmost** ChatGPT instance (`cmd - q`), leaving the other running |

*(Note: `ctrl + shift + cmd - s` in `Finder` opens the selected file in Shottr, and passes through elsewhere.)*

## CLI usage

```bash
chatgpt_switch              # switch to the other profile (uses saved mode)
chatgpt_switch focus        # focus or launch the last-active profile (ctrl - 1)
chatgpt_switch mode         # toggle concurrent ↔ single mode immediately
chatgpt_switch primary      # focus or launch primary
chatgpt_switch secondary    # focus or launch secondary
chatgpt_switch status       # show current mode, active profile, running PIDs, paths
chatgpt_switch --single     # force single-instance switch for one call (--restart alias)
chatgpt_switch --concurrent # force concurrent switch for one call
```

Mode is persisted in `~/Library/Application Support/Codex-Profiles/mode` (`concurrent` or `single`), or can be overridden per invocation via `--single` / `--concurrent` / `CHATGPT_SWITCH_MODE`.

## Custom HUD pill labels (local-only, never committed)

By default the floating HUD pill (`display_watcher --hud`) shows
`ChatGPT · primary` and `ChatGPT · secondary` so no personal labels enter the
public dotfiles repo.

To show custom names in the pill, create an untracked file at
`~/Library/Application Support/Codex-Profiles/labels`:

```ini
primary=Personal
secondary=Work
```

- **Instant switch** (both open): floating green pill only (`--hud-dim 0.0 --hud-flash 0.9`, no screen dimming, never steals focus), shown **only on ChatGPT's monitor and space** (`--hud-display <uuid> --hud-current-space`).
- **Cold launch / mode switch**: 73 % dimmed backdrop + pulsing yellow pill (`switching ChatGPT · <label>`), popping green once the window appears — also scoped **only to ChatGPT's monitor and space** (other monitors remain undimmed).

## Marking the two Dock icons (concurrent mode)

ChatGPT/Codex stores its **Dock icon preference** (`dock-icon-preference`)
separately inside each profile's `CODEX_HOME`, and each running process sets
its own Dock icon independently from the built-in styles (**ChatGPT**,
**Codex**, **Space**):

- Open **Settings → Appearance → App / Dock icon** inside each ChatGPT window
  and pick a different icon for each profile (for example, **Codex** on one
  profile and **Space** on the other — both explicitly override the running
  Dock tile so they never collide, whereas **Default** falls back to the
  bundle's Finder icon).
- Pairing distinct Dock icons with distinct Light/Dark themes and the floating
  HUD pill makes it obvious at a glance which profile is which in the Dock,
  `AltTab`, and on screen.

## Known trade-offs & updates

- **Shared Computer Use socket:** `SkyComputerUseService` uses one shared App Group socket (`~/Library/Group Containers/2DC432GLL2.com.openai.sky.CUAService/IPC/computeruse.sock`), so avoid running macOS Computer Use simultaneously in both profiles at the same moment.
- **Dock / Spotlight / `codex://` links / Sparkle updates:** Opening ChatGPT directly from macOS (outside `chatgpt_switch`) always launches Profile 1. Quit the second instance (`ctrl + alt - q`) before running an in-app Sparkle update restart.
- **Future OpenAI updates:** `/Applications/ChatGPT.app` is never modified, so normal app updates keep working. If OpenAI ever renames `CODEX_ELECTRON_USER_DATA_PATH` or restricts concurrent instances, Profile 1 (`~/.codex`) stays unaffected and `--restart` provides a sequential fallback.

## Full rollback (100 % reversible)

1. Revert the commit in `~/.config` (restores `ctrl - 1`, `ctrl + alt - q`, `ctrl + shift + cmd - s`, and `quit_script`, and removes `bin_scripts/chatgpt_switch`), then remove the symlink `~/bin/chatgpt_switch` and reload `skhd`.
2. Optionally delete Profile 2's local data:
   ```bash
   rm -rf ~/.codex-secondary "$HOME/Library/Application Support/Codex-Profiles"
   ```
Profile 1 (`~/.codex` and `~/Library/Application Support/Codex`) is never moved or altered.

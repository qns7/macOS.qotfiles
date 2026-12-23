# ChatGPT / Codex Multi-Account Profiles & Local Handover

Run up to **three** independently authenticated accounts in the unified macOS
`/Applications/ChatGPT.app` (`com.openai.codex`) — side by side or via one-key
switching — without modifying the app bundle, without storing passwords in
custom scripts, and without disturbing existing local Codex projects and
sessions. Also includes a **100 % local session handover** (`chatgpt_handover`)
to continue a rate-limited Codex coding thread in another account without
uploading anything to a public share link.

## How it works

The unified ChatGPT/Codex desktop app consists of two coupled layers:

1. **UI / browser shell ("Owl" / Chromium + Electron):** stores cookies,
   IndexedDB, and web storage in a Chromium user-data directory (encrypted via
   `ChatGPT Safe Storage` in Apple's macOS Data Protection Keychain).
2. **Codex backend (`codex app-server`):** stores local projects, threads,
   SQLite databases, config, and OAuth credentials under `CODEX_HOME`.

`bin_scripts/chatgpt_switch` uses OpenAI's own built-in isolation variables
(`CODEX_HOME`, `CODEX_ELECTRON_USER_DATA_PATH`, and Chromium's
`--user-data-dir`) to run Profiles 2 & 3 cleanly alongside Profile 1:

| Profile | `CODEX_HOME` | Chromium / Electron `userData` | Notes |
|---|---|---|---|
| **Primary** (1) | `~/.codex` | `~/Library/Application Support/Codex` | Untouched stock location; keeps all existing local Codex projects & sessions |
| **Secondary** (2) | `~/.codex-secondary` | `~/Library/Application Support/Codex-Profiles/secondary/user-data` | Completely isolated auth, cookies, local threads, and config |
| **Tertiary** (3) | `~/.codex-tertiary` | `~/Library/Application Support/Codex-Profiles/tertiary/user-data` | Completely isolated 3rd account |

State kept outside this public repo (`~/Library/Application Support/Codex-Profiles/`):

- `active` — plain text (`primary`, `secondary`, or `tertiary`), tracks the last-active profile for `ctrl - 1`.
- `mode` — plain text (`concurrent` or `single`, default `concurrent`), toggled via `ctrl + shift + alt - s`.
- `labels` *(optional)* — friendly display names shown in the floating HUD pill and `ai_panel` dropdown (see below).

## Authentication & Keychain security

- **No passwords or tokens are stored by our scripts.** You sign into each
  profile once via ChatGPT's normal login flow.
- Each profile's `config.toml` sets:
  ```toml
  cli_auth_credentials_store = "keyring"

  [features]
  secret_auth_storage = true
  ```
  This instructs OpenAI's signed `CodexCLI.app` to store Codex OAuth tokens
  encrypted in `$CODEX_HOME/secrets/codex_auth.age` with its passphrase in
  **macOS Keychain** (`service = "codex"`, `account = "secrets|<sha256>"`)
  instead of a plaintext `auth.json`. Because `CodexCLI` SHA-256 hashes
  `realpath(CODEX_HOME)` to compute the Keychain account ID, all three profiles
  get separate Keychain entries with zero collision.
- Chromium cookies/storage in each profile's `user-data` directory are
  automatically encrypted with `ChatGPT Safe Storage` in macOS Data
  Protection Keychain.

## Hotkeys

Defined in `skhd/ctrl_hotkeys`:

| Hotkey | Where | Action |
|---|---|---|
| `ctrl - 1` | anywhere | Focus the **last-active** ChatGPT profile (if running); focus any running profile if others were closed; or on a cold start, launch **all 3** profiles focusing the last-active one (`concurrent` mode) / launch only the last-active profile (`single` mode) |
| `ctrl + shift + cmd - s` | in `ChatGPT` | Cycle to the next ChatGPT profile (`1 → 2 → 3 → 1`; instant focus in `concurrent` mode; clean quit + relaunch in `single` mode) |
| `ctrl + shift + alt - s` | in `ChatGPT` | Toggle **concurrent ↔ single** mode immediately (`concurrent → single` keeps the front window and cleanly quits the other instances; `single → concurrent` launches the stopped instances right away) |
| `ctrl + shift + cmd - h` | in `ChatGPT` | **100 % local session handover:** distill the active Codex thread + live git state to clipboard & `/tmp/codex-handover/`, switch to the freshest non-rate-limited profile, and flash `Handover copied → <label> (⌘N, ⌘V)` |
| `ctrl + cmd - q` | in `ChatGPT` | Gracefully quit **all** running ChatGPT instances (`NSRunningApplication.terminate`) and remember the frontmost profile for the next `ctrl - 1` |
| `ctrl + alt - q` | in `ChatGPT` | Gracefully quit **only the frontmost** ChatGPT instance (`cmd - q`), leaving the others running |
| `ctrl + shift + cmd - a` | anywhere | Toggle the `C:1:2:3:G` AI quota & status dropdown (`ai_panel`); clicking `1` / `2` / `3` jumps straight to that profile |

*(Note: `ctrl + shift + cmd - s` in `Finder` opens the selected file in Shottr, and passes through elsewhere. `ctrl + shift + cmd - h` passes through everywhere outside ChatGPT.)*

## 100 % Local Session Handover (`chatgpt_handover`)

When an active Codex coding session hits its usage limit (5h or 7d `0 %`):

1. Press **`ctrl + shift + cmd - h`** inside that ChatGPT window (or run `chatgpt_handover` in a terminal).
2. `bin_scripts/chatgpt_handover` works **100 % offline** — no cloud upload, no public `chatgpt.com` share link, no 10 MiB sharing cap, and no API tokens required:
   - Matches the frontmost ChatGPT window to its local thread in `$CODEX_HOME/state_5.sqlite` and stream-parses its `rollout-*.jsonl`.
   - Extracts your original instructions, follow-up user messages, latest assistant replies / interrupted mid-turn updates, and recent tool activity (filtering out runtime `<environment_context>` wrappers, developer prompts, and encrypted blobs, and scrubbing obvious secret/token patterns).
   - Appends live read-only git state (`branch`, `HEAD`, recent commits, `git status --short`, staged/unstaged `--stat`) from the project's working directory.
   - Writes a fuller archive (`0600`, auto-pruned after 14 days) to `/tmp/codex-handover/<timestamp>_<slug>.md`.
   - Copies a ready-to-paste continuation prompt + concise handover briefing to the macOS clipboard (`pbcopy`).
   - Checks cached `ai_usage` quotas to pick the **freshest non-rate-limited target profile** (skipping any other profile at `0 %`, breaking ties in `1 → 2 → 3 → 1` order), switches ChatGPT to it, and flashes a scoped green pill on ChatGPT's monitor/space.
3. In the target account, open a new chat in the same project folder (`⌘N`) and press **`⌘V` + `Enter`**.

CLI flags:

```bash
chatgpt_handover                       # auto-detect front profile & thread, pick freshest target, switch
chatgpt_handover --from primary --to tertiary
chatgpt_handover --thread <uuid|path>  # target a specific thread ID prefix or rollout .jsonl file
chatgpt_handover --no-switch           # copy handover & write archive without switching windows
chatgpt_handover --stdout              # print handover Markdown to stdout (dry run)
chatgpt_handover --self-test           # offline unit tests
```

## `chatgpt_switch` CLI usage

```bash
chatgpt_switch              # cycle to the next profile (1 → 2 → 3 → 1)
chatgpt_switch focus        # focus or cold-start (ctrl - 1)
chatgpt_switch mode         # toggle concurrent ↔ single mode immediately
chatgpt_switch primary      # focus or launch profile 1
chatgpt_switch secondary    # focus or launch profile 2
chatgpt_switch tertiary     # focus or launch profile 3
chatgpt_switch status       # show current mode, active profile, running PIDs, paths
chatgpt_switch --single     # force single-instance switch for one call (--restart alias)
chatgpt_switch --concurrent # force concurrent switch for one call
```

Mode is persisted in `~/Library/Application Support/Codex-Profiles/mode` (`concurrent` or `single`), or can be overridden per invocation via `--single` / `--concurrent` / `CHATGPT_SWITCH_MODE`.

## Custom HUD pill & bar labels (local-only, never committed)

By default the floating HUD pill (`display_watcher --hud`) and `ai_panel` show
`primary`, `secondary`, and `tertiary` so no personal labels enter the public
dotfiles repo.

To show custom names, edit the untracked file at
`~/Library/Application Support/Codex-Profiles/labels`:

```ini
primary=Account1
secondary=Account2
tertiary=Account3
```

- **Instant switch / handover** (already open): floating green pill only (`--hud-dim 0.0`, no screen dimming, never steals focus), shown **only on ChatGPT's monitor and space** (`--hud-display <uuid> --hud-current-space`).
- **Cold launch / mode switch**: 73 % dimmed backdrop + pulsing yellow pill, popping green once windows appear — also scoped **only to ChatGPT's monitor and space** (other monitors remain undimmed).

## Marking the Dock icons (concurrent mode)

ChatGPT/Codex stores its **Dock icon preference** (`dock-icon-preference`)
separately inside each profile's `CODEX_HOME`, with three built-in styles
(**Default / ChatGPT**, **Codex**, **Space**) under **Settings → General →
Appearance → Dock icon**. Because choosing **Codex** or **Space** also updates
the Finder bundle icon (which **Default** falls back to), setting **Codex** on
one profile and **Space** on another guarantees two distinct Dock tiles; with
three concurrent profiles, the third shares one of those styles in the Dock
while the HUD pill and `C:1:2:3:G` `*` marker distinguish all three cleanly.

## Known trade-offs & updates

- **Shared Computer Use socket:** `SkyComputerUseService` uses one shared App Group socket (`~/Library/Group Containers/2DC432GLL2.com.openai.sky.CUAService/IPC/computeruse.sock`), so avoid running macOS Computer Use simultaneously in multiple profiles at the same moment.
- **Dock / Spotlight / `codex://` links / Sparkle updates:** Opening ChatGPT directly from macOS (outside `chatgpt_switch`) always launches Profile 1. Quit extra instances (`ctrl + alt - q`) before running an in-app Sparkle update restart.
- **Future OpenAI updates:** `/Applications/ChatGPT.app` is never modified, so normal app updates keep working. If OpenAI ever renames `CODEX_ELECTRON_USER_DATA_PATH` or restricts concurrent instances, Profile 1 (`~/.codex`) stays unaffected and `--restart` provides a sequential fallback.

## Full rollback (100 % reversible)

1. Revert the commits in `~/.config`, remove the symlinks `~/bin/chatgpt_switch` and `~/bin/chatgpt_handover`, and reload `skhd` / `sketchybar`.
2. Optionally delete Profiles 2 & 3 local data:
   ```bash
   rm -rf ~/.codex-secondary ~/.codex-tertiary "$HOME/Library/Application Support/Codex-Profiles" /tmp/codex-handover
   ```
Profile 1 (`~/.codex` and `~/Library/Application Support/Codex`) is never moved or altered.

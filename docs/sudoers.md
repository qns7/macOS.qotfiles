# sudo rules this setup relies on

Nothing here is installed automatically — sudo rules are edited by hand with `sudo visudo`
(alias `sv`) or written to `/private/etc/sudoers.d/`.

## yabai scripting addition (required)

`yabai/yabairc` runs `sudo yabai --load-sa` on start and whenever the Dock restarts.
The rule is pinned to the sha256 of the yabai binary, so it must be **refreshed after every
yabai upgrade** — that's what the `uy` alias in `.zshrc` does:

```bash
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 $(which yabai) | cut -d " " -f 1) $(which yabai) --load-sa" \
  | sudo tee /private/etc/sudoers.d/yabai
```

## coreaudiod restart (used by `custom_wake`)

`bin_scripts/custom_wake` runs `sudo -n killall coreaudiod` on every run (after waking), to
reset the Babyface ↔ SoundID Reference connection. `-n` means "never ask for a password": without a matching NOPASSWD
rule the restart silently fails and the rest of the script carries on.

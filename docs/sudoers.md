# sudo rules this setup relies on

Nothing here is installed automatically — sudo rules are edited by hand with `sudo visudo`
(alias `sv`) or written to `/private/etc/sudoers.d/`.

## yabai scripting addition (required)

`yabai/yabairc` runs `sudo yabai --load-sa` on start and whenever the Dock restarts.
The rule is pinned to the sha256 of the yabai binary, so it must be **refreshed after every
yabai upgrade** — that's what the `uy` function in `.zshrc` does:

```bash
y=$(command -v yabai)
echo "$(whoami) ALL=(root) NOPASSWD: sha256:$(shasum -a 256 "$y" | cut -d " " -f 1) $y --load-sa" > /tmp/yabai.sudoers
sudo visudo -cf /tmp/yabai.sudoers \
  && sudo install -m 0440 -o root -g wheel /tmp/yabai.sudoers /private/etc/sudoers.d/yabai
rm -f /tmp/yabai.sudoers
```

(`visudo -cf` checks the rule first — a broken file in `sudoers.d` breaks
sudo altogether.)

## coreaudiod restart (used by `custom_wake`)

`bin_scripts/custom_wake` runs `sudo -n killall coreaudiod` on every run (after waking), to
reset the Babyface ↔ SoundID Reference connection. `-n` means "never ask for a password": without a matching NOPASSWD
rule the restart silently fails and the rest of the script carries on.

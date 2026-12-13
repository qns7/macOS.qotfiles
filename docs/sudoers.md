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

`bin_scripts/custom_wake` resets SoundID's IPC proxy (`sudo -n launchctl kickstart -k system/com.sonarworks.soundid.reference.systemwide.ipc_proxy`) and restarts Core Audio (`sudo -n killall coreaudiod`, with a `sudo -n killall -9 coreaudiod` fallback if Core Audio hangs) whenever Core Audio stops answering or the attached Babyface Pro doesn't show up in Core Audio (skipped when Core Audio is already healthy, to avoid a `SoundID Reference.driver` 5.13.9 spin loop on macOS 26). `-n` means "never ask for a password": without a matching NOPASSWD rule the restart silently fails and the rest of the script carries on.

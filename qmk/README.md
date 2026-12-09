# Keychron Q1 V1 (ISO) — QMK firmware

| File | What |
|---|---|
| `keymap.c` | the keymap `Q` that is on the keyboard (flashed 27 May 2025) |
| `keychron_q1_iso_Q.hex` | the compiled firmware of exactly that keymap |

## Where `keymap.c` comes from

The source of the last build (27 May 2025) was lost — only the compiled firmware
survived. So `keymap.c` was **rebuilt from the firmware**: QMK stores the keymap
as a plain table in the `.hex`. The table's key order was learned from the
24 May 2025 build, whose source and firmware both still exist (they agree on
327 of 332 keys; the other five were edits that were compiled but never saved
back to the source). Reading the rebuilt file back gives exactly the firmware's
table again (332 / 332 keys), and it matches the keymap drawn in
`skhd/q1_specific` and the keys skhd and Karabiner listen for (P1–P3 = keypad
1–3, F13–F18).

Layers: `BASE` and `FN` are used; `BASE2` / `FN2` (the "Win" position of the
Mac/Win switch) are fully transparent, so the switch makes no difference.

## Build and flash

The firmware was built with QMK 0.20.4 on Windows (QMK MSYS):

- keyboard: `keychron/q1/iso` — the Q1 V1 has an AVR chip (ATmega32U4), so the
  firmware is a `.hex` file
- keymap: put `keymap.c` into `keyboards/keychron/q1/iso/keymaps/Q/`
- build: `qmk compile -kb keychron/q1/iso -km Q`

To flash, put the keyboard into its bootloader (usually: unplug it, hold `Esc`,
plug it back in — confirm in Keychron's guide for the Q1 V1) and flash the `.hex`
with a DFU flasher, e.g. `qmk flash` or `dfu-programmer`. QMK keeps renaming keyboards between versions —
newer QMK may call this board `keychron/q1v1/iso`; check the current QMK docs
before building.

// ─────────────────────────────────────────────────────────────────────────────
// Keychron Q1 V1 (ISO) — QMK keymap "Q", as flashed on 27 May 2025.
//
// REBUILT from the compiled firmware keychron_q1_iso_Q.hex (27 May 2025): the
// source of that build was lost, so it was decoded from the firmware, using the
// key layout learned from the 24 May 2025 source/firmware pair. See README.md.
// BASE2 / FN2 (Win position of the Mac/Win switch) are fully transparent.
// ─────────────────────────────────────────────────────────────────────────────

#include QMK_KEYBOARD_H

enum layers{
  BASE,
  FN,
  BASE2,
  FN2
};

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [BASE] = LAYOUT_iso_83(
        KC_ESC,     KC_F1,      KC_F2,      KC_F3,      KC_F4,      KC_F5,      KC_F6,      KC_F7,      KC_F8,      KC_F9,      KC_F10,     KC_F11,     KC_F12,     KC_F13,     KC_F14,
        KC_NUBS,    KC_1,       KC_2,       KC_3,       KC_4,       KC_5,       KC_6,       KC_7,       KC_8,       KC_9,       KC_0,       KC_MINS,    KC_EQL,     KC_BSPC,    KC_P1,
        KC_TAB,     KC_Q,       KC_W,       KC_E,       KC_R,       KC_T,       KC_Y,       KC_U,       KC_I,       KC_O,       KC_P,       KC_LBRC,    KC_RBRC,    KC_P2,
        KC_CAPS,    KC_A,       KC_S,       KC_D,       KC_F,       KC_G,       KC_H,       KC_J,       KC_K,       KC_L,       KC_SCLN,    KC_QUOT,    KC_NUHS,    KC_ENT,     KC_P3,
        KC_LSFT,    KC_GRV,     KC_Z,       KC_X,       KC_C,       KC_V,       KC_B,       KC_N,       KC_M,       KC_COMM,    KC_DOT,     KC_SLSH,    KC_RSFT,    KC_UP,
        MO(FN),     KC_LOPT,    KC_LCMD,    KC_SPC,     KC_RCMD,    KC_ROPT,    MO(FN),     KC_LEFT,    KC_DOWN,    KC_RGHT),

    [FN] = LAYOUT_iso_83(
        C(KC_ESC),  KC_BRID,    KC_BRIU,    KC_F15,     KC_F16,     KC_F17,     KC_F18,     KC_MRWD,    KC_MPLY,    KC_MFFD,    KC_MUTE,    KC_VOLD,    KC_VOLU,    S(KC_F13),  S(KC_F14),
        C(KC_NUBS), C(KC_1),    C(KC_2),    C(KC_3),    C(KC_4),    C(KC_5),    C(KC_6),    C(KC_7),    C(KC_8),    C(KC_9),    C(KC_0),    C(KC_MINS), C(KC_EQL),  KC_DEL,     S(KC_P1),
        C(KC_TAB),  C(KC_Q),    C(KC_W),    C(KC_E),    C(KC_R),    C(KC_T),    C(KC_Y),    C(KC_U),    C(KC_I),    C(KC_O),    C(KC_P),    C(KC_LBRC), C(KC_RBRC), S(KC_P2),
        C(KC_CAPS), C(KC_A),    C(KC_S),    C(KC_D),    C(KC_F),    C(KC_G),    C(KC_H),    C(KC_J),    C(KC_K),    C(KC_L),    C(KC_SCLN), C(KC_QUOT), C(KC_NUHS), C(KC_ENT),  S(KC_P3),
        _______,    C(KC_GRV),  C(KC_Z),    C(KC_X),    C(KC_C),    C(KC_V),    C(KC_B),    C(KC_N),    C(KC_M),    C(KC_COMM), C(KC_DOT),  C(KC_SLSH), _______,    KC_PGUP,
        _______,    _______,    _______,    C(KC_SPC),  _______,    _______,    _______,    KC_HOME,    KC_PGDN,    KC_END),

    [BASE2] = LAYOUT_iso_83(
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______),

    [FN2] = LAYOUT_iso_83(
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,
        _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______,    _______)
};

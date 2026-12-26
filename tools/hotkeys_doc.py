#!/usr/bin/env python3
# ─────────────────────────────────────────────────────────────────────────────
# hotkeys_doc.py — write docs/hotkeys.md: every skhd hotkey and Karabiner rule,
#                  generated from the config files, so the list never goes stale.
#
# Action text = the comment after a binding if there is one, else the command.
# Run by: ug (before each commit), or by hand: python3 tools/hotkeys_doc.py
# ─────────────────────────────────────────────────────────────────────────────
import json
import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SKHD_FILES = [  # in the order skhdrc loads them, skhdrc itself first
    ("skhdrc", "General"),
    ("q1_specific", "Keychron Q1 keys"),
    ("deactivation_of_stock_hotkeys", "Blocked macOS shortcuts"),
    ("window_space_and_display_management", "Windows, spaces, displays"),
    ("ctrl_hotkeys", "ctrl layer: apps and tools"),
    ("fn_hotkeys", "fn layer: characters and tools"),
]


def split_comment(text):
    """Split 'command  # comment' at the first unquoted ' #'."""
    quote = None
    for i, c in enumerate(text):
        if quote:
            if c == quote:
                quote = None
        elif c in "\"'":
            quote = c
        elif c == "#" and (i == 0 or text[i - 1].isspace()):
            return text[:i].strip(), text[i + 1:].strip()
    return text.strip(), ""


def describe(command, comment):
    if comment and not comment.lower().startswith(("replaces", "todo")):
        return comment
    if comment:  # a note about the binding, not a description: show the action too
        return describe(command, "") + " — " + comment
    if command == "return":
        return "*blocked*"
    if command == "~":
        return "*passes through*"
    return "`" + (command if len(command) <= 70 else command[:67] + "…") + "`"


def cell(text):
    return text.replace("|", "\\|")


def skhd_rows(path):
    rows, block = [], None
    for raw in path.read_text().splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or line.startswith("."):
            continue
        if block:
            if line.startswith("]"):
                block = None
                continue
            m = re.match(r'^("[^"]*"|\*)\s*(:|~)\s*(.*)$', line)
            if m:
                app = m.group(1).strip('"')
                cmd, comment = split_comment(m.group(3)) if m.group(2) == ":" else ("~", "")
                rows.append((block, "in " + app if app != "*" else "elsewhere", describe(cmd, comment)))
            continue
        m = re.match(r"^(.+?)\s*\[\s*(?:#\s*(.*))?$", line)
        if m and ":" not in m.group(1):
            block = m.group(1).strip()
            continue
        m = re.match(r"^(.+?)\s:\s?(.*)$", line)
        if m and not line.startswith('"'):
            cmd, comment = split_comment(m.group(2))
            rows.append((m.group(1).strip(), "", describe(cmd, comment)))
    return rows


def main():
    out = [
        "# Hotkeys",
        "",
        "Generated from `skhd/` and `karabiner/karabiner.json` by `tools/hotkeys_doc.py`",
        "(runs with every `ug`). Don't edit by hand — edit the config and its comments.",
        "",
        "Key names: `0x29` ö · `0x27` ä · `0x21` ü · `0x1E` + · `0x2A` # · `0x2C` - ·",
        "`0x2B` , · `0x2F` . · `0x32` < · `0x0A` ^ · `0x12` 1 · `0x13` 2 · `0x14` 3 · `0x4C` keypad enter ·",
        "`0x53` / `0x54` Q1 keys P1 / P2 · hyper = ctrl + alt + cmd + shift",
        "",
    ]
    for name, title in SKHD_FILES:
        rows = skhd_rows(REPO / "skhd" / name)
        out += [f"## {title} (`skhd/{name}`)", "", "| Hotkey | Where | Action |", "|---|---|---|"]
        out += [f"| `{cell(k)}` | {w} | {cell(a)} |" for k, w, a in rows]
        out.append("")

    config = json.loads((REPO / "karabiner" / "karabiner.json").read_text())
    # The selected profile, unless that's the empty "OFF" one that click_kb
    # switches to while cleaning the keyboard: then the first one with rules.
    profiles = [p for p in config["profiles"] if p.get("complex_modifications", {}).get("rules")]
    profile = next((p for p in profiles if p.get("selected")), profiles[0])
    rules = profile["complex_modifications"]["rules"]
    active = [r for r in rules if r.get("enabled", True)]
    disabled = [r for r in rules if not r.get("enabled", True)]
    out += ["## Karabiner rules (checked top to bottom, the first match wins)", ""]
    for i, r in enumerate(active, 1):
        prefix = f"{i}. "
        out.append(f"{prefix}{r['description']}")
        indent = " " * len(prefix)
        for note in r.get("description_notes", []):
            out.append(f"{indent}- {note[2:] if note.startswith('- ') else note}")
    if disabled:
        out += ["", "Switched off (kept in `karabiner.json`, not active):", ""]
        for r in disabled:
            out.append(f"- {r['description']}")
            for note in r.get("description_notes", []):
                out.append(f"  - {note[2:] if note.startswith('- ') else note}")
    simple = profile.get("simple_modifications", [])
    if simple:
        out += ["", "Simple modifications:", ""]
        for s in simple:
            src = s["from"].get("key_code")
            dst = s["to"][0].get("key_code") or s["to"][0].get("apple_vendor_top_case_key_code")
            out.append(f"- `{src}` → `{dst}`")
    generated = "\n".join(out) + "\n"
    target = REPO / "docs" / "hotkeys.md"
    if "--check" in sys.argv[1:]:
        current = target.read_text() if target.exists() else ""
        if current != generated:
            print("docs/hotkeys.md is out of date — run: python3 tools/hotkeys_doc.py", file=sys.stderr)
            sys.exit(1)
        return
    target.write_text(generated)


if __name__ == "__main__":
    main()

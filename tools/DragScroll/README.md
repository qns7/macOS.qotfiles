# DragScroll (my version)

Scroll by moving the mouse while holding a key combination: the pointer stays
where it is, the mouse movement becomes scrolling.

| hold | moving the mouse |
|---|---|
| `ctrl + cmd` | scrolls up / down |
| `ctrl + cmd + shift` | scrolls left / right |

Speed: `defaults write com.emreyolcu.DragScroll speed -int 3` (default 3).

Based on [emreyolcu/drag-scroll](https://github.com/emreyolcu/drag-scroll)
(MIT, see LICENSE). The original activates with a mouse button or shift;
`DragScroll/main.c` is rewritten for the modifier-only version above.

**Build:** `tools/DragScroll/build.sh /Applications` — Command Line Tools
only (`xcode-select --install`), no Xcode; `install.sh` does this when
DragScroll.app is missing. Then grant Accessibility access and add it to
System Settings › General › Login Items. (A rebuilt copy has a new ad-hoc
signature, so macOS asks for Accessibility access again.) The Xcode project
still works too: Product › Archive → copy `DragScroll.app` to /Applications.

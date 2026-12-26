// ─────────────────────────────────────────────────────────────────────────────
// mouse_guard — fast (~3 ms) cursor query, move, and "did the user move the
//               mouse?" guard for automatic mouse centring.
//
// Why a tiny stateless Swift CLI instead of cliclick + bash:
//   • cliclick has a hardcoded ≥ 20 ms wait (~30 ms per call) and uses a
//     default CGEventSource (0.25 s local hardware event suppression).
//     mouse_guard reads the cursor or posts a move in ~3 ms with a private
//     event source and 0 s suppression interval, never freezing real input or
//     polluting kCGEventSourceStateHIDSystemState.
//   • Checks whether the user took over the mouse (moved ≥ threshold points
//     from the anchor snapshot taken when the hotkey/script started, or is
//     currently holding a mouse button) and suppresses automatic centring so
//     fast mouse work isn't yanked back.
//   • When no --anchor is given (unwrapped skhd one-liners), falls back to
//     comparing macOS's HID timers: suppresses if a real HID mouse move/drag
//     happened more recently than the last key/modifier/click event.
//
// Usage:
//   mouse_guard pos
//   mouse_guard ok [--buttons-only] [--anchor X,Y] [--threshold N]
//   mouse_guard move [--if-ok] [--anchor X,Y] [--threshold N] X,Y
//   mouse_guard --self-test
//
// Built by: install.sh (swiftc -O, signed com.q.mouse_guard, linked in ~/bin)
// ─────────────────────────────────────────────────────────────────────────────
import CoreGraphics
import Foundation

let defaultThreshold: Double = 20.0

struct Point: Equatable {
    let x: Double
    let y: Double
}

func parsePoint(_ raw: String) -> Point? {
    let parts = raw.split(separator: ",", maxSplits: 2, omittingEmptySubsequences: false)
    guard parts.count == 2 else { return nil }
    func parseCoord(_ s: Substring) -> Double? {
        var str = s.trimmingCharacters(in: .whitespaces)
        if str.hasPrefix("=") { str.removeFirst() }
        guard let v = Double(str), v.isFinite else { return nil }
        return v
    }
    guard let x = parseCoord(parts[0]), let y = parseCoord(parts[1]) else { return nil }
    return Point(x: x, y: y)
}

func formatPoint(_ p: Point) -> String {
    "\(Int(floor(p.x))),\(Int(floor(p.y)))"
}

func distance(_ a: Point, _ b: Point) -> Double {
    hypot(a.x - b.x, a.y - b.y)
}

struct GuardSnapshot {
    let currentPos: Point?
    let anyButtonDown: Bool
    let secondsSinceMouseMove: Double
    let secondsSinceTrigger: Double
}

// Pure decision function (unit-tested by --self-test).
// Returns true when automatic centring may proceed, false when it should be suppressed.
func shouldAllowCentering(
    snapshot: GuardSnapshot,
    anchor: Point?,
    threshold: Double
) -> Bool {
    if snapshot.anyButtonDown {
        return false
    }
    if let anchor = anchor {
        guard let cur = snapshot.currentPos else { return true }
        return distance(cur, anchor) < threshold
    }
    // No anchor passed (e.g. an inline skhd command): suppress if a real HID
    // mouse move or drag happened more recently than the last key/modifier/click.
    if snapshot.secondsSinceMouseMove < snapshot.secondsSinceTrigger {
        return false
    }
    return true
}

func currentCursorPoint() -> Point? {
    guard let ev = CGEvent(source: nil) else { return nil }
    let loc = ev.location
    return Point(x: Double(loc.x), y: Double(loc.y))
}

func isAnyMouseButtonDown() -> Bool {
    let buttons: [CGMouseButton] = [.left, .right, .center]
    return buttons.contains { CGEventSource.buttonState(.combinedSessionState, button: $0) }
}

func liveSnapshot() -> GuardSnapshot {
    let state: CGEventSourceStateID = .hidSystemState
    let mouseEvents: [CGEventType] = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
    ]
    let triggerEvents: [CGEventType] = [
        .keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]
    let tMouse = mouseEvents.map { CGEventSource.secondsSinceLastEventType(state, eventType: $0) }.min() ?? .infinity
    let tTrigger = triggerEvents.map { CGEventSource.secondsSinceLastEventType(state, eventType: $0) }.min() ?? .infinity
    return GuardSnapshot(
        currentPos: currentCursorPoint(),
        anyButtonDown: isAnyMouseButtonDown(),
        secondsSinceMouseMove: tMouse,
        secondsSinceTrigger: tTrigger
    )
}

func moveCursor(to target: Point) {
    let cgPoint = CGPoint(x: target.x, y: target.y)
    let src = CGEventSource(stateID: .privateState)
    src?.localEventsSuppressionInterval = 0.0
    if let ev = CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: cgPoint, mouseButton: .left) {
        ev.post(tap: .cghidEventTap)
    } else {
        CGWarpMouseCursorPosition(cgPoint)
    }
}

enum Command: Equatable {
    case pos
    case ok(anchor: Point?, threshold: Double, buttonsOnly: Bool)
    case move(target: Point, ifOk: Bool, anchor: Point?, threshold: Double)
    case selfTest
}

func parseArgs(_ args: [String]) -> Command? {
    guard let sub = args.first else { return nil }
    let rest = Array(args.dropFirst())

    switch sub {
    case "pos":
        return rest.isEmpty ? .pos : nil
    case "--self-test":
        return rest.isEmpty ? .selfTest : nil
    case "ok", "move":
        var anchor: Point? = nil
        var threshold: Double = defaultThreshold
        var ifOk = false
        var buttonsOnly = false
        var positional: [String] = []
        var i = 0
        while i < rest.count {
            switch rest[i] {
            case "--anchor":
                guard i + 1 < rest.count else { return nil }
                // Ignore empty/malformed anchor instead of crashing callers.
                anchor = parsePoint(rest[i + 1])
                i += 2
            case "--threshold":
                guard i + 1 < rest.count, let t = Double(rest[i + 1]), t.isFinite, t >= 0 else { return nil }
                threshold = t
                i += 2
            case "--if-ok":
                guard sub == "move" else { return nil }
                ifOk = true
                i += 1
            case "--buttons-only":
                guard sub == "ok" else { return nil }
                buttonsOnly = true
                i += 1
            default:
                positional.append(rest[i])
                i += 1
            }
        }
        if sub == "ok" {
            return positional.isEmpty ? .ok(anchor: anchor, threshold: threshold, buttonsOnly: buttonsOnly) : nil
        } else {
            guard positional.count == 1, let target = parsePoint(positional[0]) else { return nil }
            return .move(target: target, ifOk: ifOk, anchor: anchor, threshold: threshold)
        }
    default:
        return nil
    }
}

func runSelfTest() -> Int32 {
    var passed = 0
    var failed = 0
    func check(_ name: String, _ cond: Bool) {
        if cond {
            passed += 1
        } else {
            failed += 1
            fputs("FAIL  \(name)\n", stderr)
        }
    }

    // Coordinate parsing & formatting
    check("parse positive", parsePoint("1280,720") == Point(x: 1280, y: 720))
    check("parse negative", parsePoint("-1280,-40") == Point(x: -1280, y: -40))
    check("parse cliclick =", parsePoint("=-1280,=720") == Point(x: -1280, y: 720))
    check("parse invalid", parsePoint("abc") == nil && parsePoint("1,2,3") == nil && parsePoint("") == nil)
    check("format floor", formatPoint(Point(x: 1280.9, y: -10.2)) == "1280,-11")

    // Anchor + deadzone logic
    let idle = GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, secondsSinceMouseMove: 5.0, secondsSinceTrigger: 0.1)
    check("same position allowed", shouldAllowCentering(snapshot: idle, anchor: Point(x: 400, y: 300), threshold: 20))
    check("small jitter (14 px) allowed", shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 410, y: 310), anyButtonDown: false, secondsSinceMouseMove: 0.01, secondsSinceTrigger: 0.1), anchor: Point(x: 400, y: 300), threshold: 20))
    check("exact threshold (20 px) suppressed", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 420, y: 300), anyButtonDown: false, secondsSinceMouseMove: 0.5, secondsSinceTrigger: 0.1), anchor: Point(x: 400, y: 300), threshold: 20))
    check("large move (150 px) suppressed even after stopping", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 550, y: 300), anyButtonDown: false, secondsSinceMouseMove: 0.8, secondsSinceTrigger: 0.9), anchor: Point(x: 400, y: 300), threshold: 20))
    check("negative display move suppressed", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: -1200, y: 720), anyButtonDown: false, secondsSinceMouseMove: 0.1, secondsSinceTrigger: 0.2), anchor: Point(x: -1280, y: 720), threshold: 20))

    // Button-held always suppresses
    let held = GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: true, secondsSinceMouseMove: 10.0, secondsSinceTrigger: 0.05)
    check("button down suppresses with anchor", !shouldAllowCentering(snapshot: held, anchor: Point(x: 400, y: 300), threshold: 20))
    check("button down suppresses without anchor", !shouldAllowCentering(snapshot: held, anchor: nil, threshold: 20))

    // No-anchor HID-timer fallback
    check("fallback allows when mouse moved before hotkey", shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, secondsSinceMouseMove: 0.25, secondsSinceTrigger: 0.08), anchor: nil, threshold: 20))
    check("fallback suppresses when mouse moved after hotkey", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, secondsSinceMouseMove: 0.05, secondsSinceTrigger: 0.25), anchor: nil, threshold: 20))

    // Argument parsing
    check("args pos", parseArgs(["pos"]) == .pos)
    check("args ok default", parseArgs(["ok"]) == .ok(anchor: nil, threshold: defaultThreshold, buttonsOnly: false))
    check("args ok buttons-only", parseArgs(["ok", "--buttons-only"]) == .ok(anchor: nil, threshold: defaultThreshold, buttonsOnly: true))
    check("args ok anchor+threshold", parseArgs(["ok", "--anchor", "-100,200", "--threshold", "15"]) == .ok(anchor: Point(x: -100, y: 200), threshold: 15, buttonsOnly: false))
    check("args move if-ok", parseArgs(["move", "--if-ok", "--anchor", "10,20", "1280,720"]) == .move(target: Point(x: 1280, y: 720), ifOk: true, anchor: Point(x: 10, y: 20), threshold: defaultThreshold))
    check("args move force", parseArgs(["move", "-1280,720"]) == .move(target: Point(x: -1280, y: 720), ifOk: false, anchor: nil, threshold: defaultThreshold))
    check("args bad rejected", parseArgs(["bad"]) == nil && parseArgs(["move"]) == nil && parseArgs(["ok", "--if-ok"]) == nil && parseArgs(["move", "--buttons-only", "0,0"]) == nil)

    print("mouse_guard --self-test: \(passed)/\(passed + failed) passed")
    return failed == 0 ? 0 : 1
}

guard let cmd = parseArgs(Array(CommandLine.arguments.dropFirst())) else {
    fputs("usage: mouse_guard pos | ok [--buttons-only] [--anchor X,Y] [--threshold N] | move [--if-ok] [--anchor X,Y] [--threshold N] X,Y | --self-test\n", stderr)
    exit(2)
}

switch cmd {
case .pos:
    guard let p = currentCursorPoint() else { exit(1) }
    print(formatPoint(p))
    exit(0)
case let .ok(anchor, threshold, buttonsOnly):
    if buttonsOnly {
        exit(isAnyMouseButtonDown() ? 1 : 0)
    }
    exit(shouldAllowCentering(snapshot: liveSnapshot(), anchor: anchor, threshold: threshold) ? 0 : 1)
case let .move(target, ifOk, anchor, threshold):
    if ifOk && !shouldAllowCentering(snapshot: liveSnapshot(), anchor: anchor, threshold: threshold) {
        exit(1)
    }
    moveCursor(to: target)
    exit(0)
case .selfTest:
    exit(runSelfTest())
}

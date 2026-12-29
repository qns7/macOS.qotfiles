// ─────────────────────────────────────────────────────────────────────────────
// mouse_guard — fast (~3 ms) cursor & keyboard-input query, move, and "did the
//               user take over?" guard for automatic mouse centring / focus.
//
// Why a tiny stateless Swift CLI instead of cliclick + bash:
//   • cliclick has a hardcoded ≥ 20 ms wait (~30 ms per call) and uses a
//     default CGEventSource (0.25 s local hardware event suppression).
//     mouse_guard reads the cursor or posts a move in ~3 ms with a private
//     event source and 0 s suppression interval, never freezing real input or
//     polluting kCGEventSourceStateHIDSystemState.
//   • Checks whether the user took over before automatic centring/focus ran:
//     moved the pointer ≥ threshold points from the anchor snapshot, pressed
//     any new hardware key (keyDown counter != key-anchor, e.g. cmd+tab /
//     alt+tab or another shortcut — keyUp / modifier release never triggers),
//     or is currently holding a mouse button.
//   • When no --anchor is given (unwrapped skhd one-liners), falls back to
//     comparing macOS's HID timers: suppresses if a real HID mouse move/drag
//     happened more recently than the last key/modifier/click event.
//
// Usage:
//   mouse_guard pos
//   mouse_guard keys
//   mouse_guard state
//   mouse_guard ok [--buttons-only] [--anchor X,Y] [--key-anchor K] [--threshold N]
//   mouse_guard move [--if-ok] [--anchor X,Y] [--key-anchor K] [--threshold N] X,Y
//   mouse_guard nudge
//   mouse_guard center [--force] [--print] [--display N] [--builtin-uuid U] [--y-offset P] [--anchor X,Y] [--key-anchor K] [--threshold N] [window_id]
//   mouse_guard push <left|right|top|bottom> [--steps N] [--delta D] [--interval MS] X,Y
//   mouse_guard --self-test
//
// Built by: install.sh (swiftc -O, signed com.q.mouse_guard, linked in ~/bin)
// ─────────────────────────────────────────────────────────────────────────────
import CoreGraphics
import Darwin
import Foundation

let defaultThreshold: Double = 20.0
let pushAbortDistance: Double = 5.0
// Keep in sync with lib/common.sh (BUILTIN_DISPLAY_UUID / BUILTIN_DISPLAY_Y_OFFSET).
let defaultBuiltinDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230"
let defaultBuiltinDisplayYOffset: Double = 19.0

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
    let keyDownCount: UInt32
    let secondsSinceMouseMove: Double
    let secondsSinceTrigger: Double
}

// Pure decision function (unit-tested by --self-test).
// Returns true when automatic centring may proceed, false when it should be suppressed.
func shouldAllowCentering(
    snapshot: GuardSnapshot,
    anchor: Point?,
    keyAnchor: UInt32?,
    threshold: Double
) -> Bool {
    if snapshot.anyButtonDown {
        return false
    }
    if let keyAnchor = keyAnchor, snapshot.keyDownCount != keyAnchor {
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

func currentKeyDownCount() -> UInt32 {
    CGEventSource.counterForEventType(.hidSystemState, eventType: .keyDown)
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
        keyDownCount: currentKeyDownCount(),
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

// Pure helper (unit-tested): 1 px vertical nudge target (down by 1 px, then back).
func nudgeOffsetPoint(_ origin: Point, dy: Double = 1.0) -> Point {
    Point(x: origin.x, y: origin.y + dy)
}

// Move the cursor 1 px down and back up with a private CGEventSource and 0 s
// suppression interval (~8 ms total, replacing `cliclick m:+0,+1 && cliclick m:+0,-1`
// which takes ~60 ms and triggers 0.25 s of hardware input suppression).
func nudgeCursor(dy: Double = 1.0, delayMs: Int = 5) -> Bool {
    guard let cur = currentCursorPoint() else { return false }
    moveCursor(to: nudgeOffsetPoint(cur, dy: dy))
    if delayMs > 0 {
        usleep(useconds_t(delayMs * 1000))
    }
    moveCursor(to: cur)
    return true
}

enum EdgeDirection: String, Equatable {
    case left, right, top, bottom
}

// Pure helper (unit-tested): map screen-edge direction + magnitude into raw CGEvent deltas.
func edgeDelta(direction: EdgeDirection, magnitude: Int64) -> (dx: Int64, dy: Int64) {
    switch direction {
    case .left:   return (-magnitude, 0)
    case .right:  return (magnitude, 0)
    case .top:    return (0, -magnitude)
    case .bottom: return (0, magnitude)
    }
}

// Pure helper (unit-tested): abort an in-progress edge push if the user took
// over the pointer (moved away from the parked edge or pressed a button).
func shouldAbortPush(
    currentPos: Point?,
    parkedAt: Point,
    anyButtonDown: Bool,
    tolerance: Double = pushAbortDistance
) -> Bool {
    if anyButtonDown {
        return true
    }
    guard let cur = currentPos else { return false }
    return distance(cur, parkedAt) > tolerance
}

// Move to target (a screen edge) and emit consecutive .mouseMoved events with
// non-zero mouseEventDeltaX/Y pushing into the edge. macOS requires these
// pointer deltas ("double-dwell" edge push) to reveal the Dock in native
// fullscreen and to reliably slide down an auto-hidden menu bar.
// Returns true if all steps ran, false if aborted early on user input.
func pushEdge(to target: Point, direction: EdgeDirection, steps: Int, delta: Int64, intervalMs: Int) -> Bool {
    let cgPoint = CGPoint(x: target.x, y: target.y)
    let (dx, dy) = edgeDelta(direction: direction, magnitude: delta)
    let src = CGEventSource(stateID: .hidSystemState)
    src?.localEventsSuppressionInterval = 0.0
    if let arrive = CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: cgPoint, mouseButton: .left) {
        arrive.setIntegerValueField(.mouseEventDeltaX, value: dx)
        arrive.setIntegerValueField(.mouseEventDeltaY, value: dy)
        arrive.post(tap: .cghidEventTap)
    } else {
        CGWarpMouseCursorPosition(cgPoint)
    }
    for _ in 0..<steps {
        if intervalMs > 0 {
            usleep(useconds_t(intervalMs * 1000))
            if shouldAbortPush(currentPos: currentCursorPoint(), parkedAt: target, anyButtonDown: isAnyMouseButtonDown()) {
                return false
            }
        }
        if let push = CGEvent(mouseEventSource: src, mouseType: .mouseMoved, mouseCursorPosition: cgPoint, mouseButton: .left) {
            push.setIntegerValueField(.mouseEventDeltaX, value: dx)
            push.setIntegerValueField(.mouseEventDeltaY, value: dy)
            push.post(tap: .cghidEventTap)
        }
    }
    return true
}

enum Command: Equatable {
    case pos
    case keys
    case state
    case ok(anchor: Point?, keyAnchor: UInt32?, threshold: Double, buttonsOnly: Bool)
    case move(target: Point, ifOk: Bool, anchor: Point?, keyAnchor: UInt32?, threshold: Double)
    case nudge
    case center(
        windowId: Int?,
        expectedDisplay: Int?,
        force: Bool,
        printOnly: Bool,
        builtinUUID: String,
        builtinYOffset: Double,
        anchor: Point?,
        keyAnchor: UInt32?,
        threshold: Double
    )
    case push(direction: EdgeDirection, target: Point, steps: Int, delta: Int64, intervalMs: Int)
    case selfTest
}

struct YabaiFrame: Equatable, Decodable {
    let x: Double
    let y: Double
    let w: Double
    let h: Double
}

struct YabaiWindow: Equatable, Decodable {
    let frame: YabaiFrame
    let display: Int?
}

struct YabaiDisplay: Equatable, Decodable {
    let uuid: String?
    let frame: YabaiFrame
}

enum CenterOutcome: Equatable {
    case move(Point)
    case missingWindow
    case noTarget
}

func displayCenterPoint(_ display: YabaiDisplay, builtinUUID: String, builtinYOffset: Double) -> Point {
    let dy = (display.uuid == builtinUUID) ? builtinYOffset : 0.0
    return Point(
        x: floor(display.frame.x + display.frame.w / 2.0),
        y: floor(display.frame.y + display.frame.h / 2.0 + dy)
    )
}

func frameContains(_ frame: YabaiFrame, point: Point) -> Bool {
    point.x >= frame.x && point.x < frame.x + frame.w
        && point.y >= frame.y && point.y < frame.y + frame.h
}

// Pure decision function (unit-tested by --self-test): mirrors bin_scripts/cliclick_focus
// for normal windows, 0x0 Quick Look panels, stale frames after cross-display moves,
// explicit window IDs that disappeared, and built-in display notch offset.
func resolveCenterTarget(
    windowId: Int?,
    expectedDisplay: Int?,
    builtinUUID: String,
    builtinYOffset: Double,
    fetchWindow: (Int?) -> YabaiWindow?,
    fetchDisplay: (Int?) -> YabaiDisplay?
) -> CenterOutcome {
    let win = fetchWindow(windowId)
    if windowId != nil && win == nil {
        return .missingWindow
    }
    if let w = win, w.frame.w > 0 && w.frame.h > 0 {
        let pos = Point(
            x: floor(w.frame.x + w.frame.w / 2.0),
            y: floor(w.frame.y + w.frame.h / 2.0)
        )
        let checkDisplay = expectedDisplay ?? w.display
        if let dIdx = checkDisplay {
            if let disp = fetchDisplay(dIdx) {
                if !frameContains(disp.frame, point: pos) {
                    return .move(displayCenterPoint(disp, builtinUUID: builtinUUID, builtinYOffset: builtinYOffset))
                }
            } else if let fallbackDisp = fetchDisplay(expectedDisplay) {
                return .move(displayCenterPoint(fallbackDisp, builtinUUID: builtinUUID, builtinYOffset: builtinYOffset))
            }
        }
        return .move(pos)
    }
    if let disp = fetchDisplay(expectedDisplay) {
        return .move(displayCenterPoint(disp, builtinUUID: builtinUUID, builtinYOffset: builtinYOffset))
    }
    return .noTarget
}

enum YabaiSocketResult {
    case ok(Data)
    case yabaiError
    case transportError
}

// Query yabai directly over its Unix domain socket (/tmp/yabai_<user>.socket)
// in ~1 ms without spawning yabai/bash/jq. Falls back to the yabai CLI only if
// the socket transport itself cannot connect.
func yabaiSocketQuery(_ args: [String], timeoutMs: Int = 500) -> YabaiSocketResult {
    let sockPath = "/tmp/yabai_\(NSUserName()).socket"
    let fd = socket(AF_UNIX, SOCK_STREAM, 0)
    guard fd >= 0 else { return .transportError }
    defer { close(fd) }

    var noSigPipe: Int32 = 1
    _ = withUnsafePointer(to: &noSigPipe) { ptr in
        setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, ptr, socklen_t(MemoryLayout<Int32>.size))
    }
    var tv = timeval(tv_sec: timeoutMs / 1000, tv_usec: __darwin_suseconds_t((timeoutMs % 1000) * 1000))
    _ = withUnsafePointer(to: &tv) { ptr in
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
    }
    _ = withUnsafePointer(to: &tv) { ptr in
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
    }

    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)
    let pathBytes = Array(sockPath.utf8)
    let maxPathLen = MemoryLayout.size(ofValue: addr.sun_path)
    guard pathBytes.count < maxPathLen else { return .transportError }
    withUnsafeMutableBytes(of: &addr.sun_path) { raw in
        for (idx, byte) in pathBytes.enumerated() {
            raw[idx] = byte
        }
        raw[pathBytes.count] = 0
    }

    let addrLen = socklen_t(MemoryLayout<sockaddr_un>.size)
    let connected: Int32 = withUnsafePointer(to: &addr) { ptr in
        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
            var rc: Int32
            repeat {
                rc = connect(fd, sa, addrLen)
            } while rc != 0 && errno == EINTR
            return rc
        }
    }
    guard connected == 0 else { return .transportError }

    var payload = Data()
    for (idx, arg) in args.enumerated() {
        if idx > 0 { payload.append(0) }
        payload.append(contentsOf: arg.utf8)
    }
    payload.append(contentsOf: [0, 0])

    var length = UInt32(payload.count).littleEndian
    var msg = Data(bytes: &length, count: MemoryLayout<UInt32>.size)
    msg.append(payload)

    let sentAll: Bool = msg.withUnsafeBytes { raw in
        guard let base = raw.baseAddress else { return false }
        var total = 0
        while total < msg.count {
            let n = send(fd, base.advanced(by: total), msg.count - total, 0)
            if n < 0 {
                if errno == EINTR { continue }
                return false
            }
            if n == 0 { return false }
            total += n
        }
        return true
    }
    guard sentAll else { return .transportError }
    _ = shutdown(fd, SHUT_WR)

    var response = Data()
    var buf = [UInt8](repeating: 0, count: 16384)
    while true {
        let n = recv(fd, &buf, buf.count, 0)
        if n > 0 {
            response.append(buf, count: n)
        } else if n == 0 {
            break
        } else if errno == EINTR {
            continue
        } else {
            return .transportError
        }
    }
    guard let first = response.first else { return .yabaiError }
    if first == 0x07 {
        return .yabaiError
    }
    return .ok(response)
}

func yabaiCLIQuery(_ args: [String]) -> Data? {
    let candidates = ["/opt/homebrew/bin/yabai", "/usr/local/bin/yabai"]
    guard let bin = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
        return nil
    }
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: bin)
    proc.arguments = ["-m"] + args
    let outPipe = Pipe()
    proc.standardOutput = outPipe
    proc.standardError = FileHandle.nullDevice
    do {
        try proc.run()
    } catch {
        return nil
    }
    let data = outPipe.fileHandleForReading.readDataToEndOfFile()
    proc.waitUntilExit()
    guard proc.terminationStatus == 0, !data.isEmpty else { return nil }
    return data
}

func yabaiQuery<T: Decodable>(_ args: [String], as type: T.Type) -> T? {
    let data: Data
    switch yabaiSocketQuery(args) {
    case let .ok(d):
        data = d
    case .yabaiError:
        return nil
    case .transportError:
        guard let fallback = yabaiCLIQuery(args) else { return nil }
        data = fallback
    }
    return try? JSONDecoder().decode(T.self, from: data)
}

func fetchLiveWindow(_ windowId: Int?) -> YabaiWindow? {
    var args = ["query", "--windows", "--window"]
    if let id = windowId { args.append(String(id)) }
    return yabaiQuery(args, as: YabaiWindow.self)
}

func fetchLiveDisplay(_ displayIndex: Int?) -> YabaiDisplay? {
    var args = ["query", "--displays", "--display"]
    if let idx = displayIndex { args.append(String(idx)) }
    return yabaiQuery(args, as: YabaiDisplay.self)
}

func parseArgs(_ args: [String]) -> Command? {
    guard let sub = args.first else { return nil }
    let rest = Array(args.dropFirst())

    switch sub {
    case "pos":
        return rest.isEmpty ? .pos : nil
    case "keys":
        return rest.isEmpty ? .keys : nil
    case "state":
        return rest.isEmpty ? .state : nil
    case "nudge":
        return rest.isEmpty ? .nudge : nil
    case "--self-test":
        return rest.isEmpty ? .selfTest : nil
    case "push":
        guard let dirRaw = rest.first, let dir = EdgeDirection(rawValue: dirRaw) else { return nil }
        var steps = 5
        var delta: Int64 = 15
        var intervalMs = 40
        var positional: [String] = []
        var i = 1
        while i < rest.count {
            switch rest[i] {
            case "--steps":
                guard i + 1 < rest.count, let n = Int(rest[i + 1]), n >= 1, n <= 50 else { return nil }
                steps = n
                i += 2
            case "--delta":
                guard i + 1 < rest.count, let d = Int64(rest[i + 1]), d >= 1, d <= 500 else { return nil }
                delta = d
                i += 2
            case "--interval":
                guard i + 1 < rest.count, let ms = Int(rest[i + 1]), ms >= 0, ms <= 500 else { return nil }
                intervalMs = ms
                i += 2
            default:
                positional.append(rest[i])
                i += 1
            }
        }
        guard positional.count == 1, let target = parsePoint(positional[0]) else { return nil }
        return .push(direction: dir, target: target, steps: steps, delta: delta, intervalMs: intervalMs)
    case "center":
        var expectedDisplay: Int? = nil
        var force = false
        var printOnly = false
        var builtinUUID = defaultBuiltinDisplayUUID
        var builtinYOffset = defaultBuiltinDisplayYOffset
        var anchor: Point? = nil
        var keyAnchor: UInt32? = nil
        var threshold: Double = defaultThreshold
        var positional: [String] = []
        var i = 0
        while i < rest.count {
            switch rest[i] {
            case "--force":
                force = true
                i += 1
            case "--print":
                printOnly = true
                i += 1
            case "--display":
                guard i + 1 < rest.count, let d = Int(rest[i + 1]), d >= 1 else { return nil }
                expectedDisplay = d
                i += 2
            case "--builtin-uuid":
                guard i + 1 < rest.count, !rest[i + 1].isEmpty else { return nil }
                builtinUUID = rest[i + 1]
                i += 2
            case "--y-offset":
                guard i + 1 < rest.count, let y = Double(rest[i + 1]), y.isFinite else { return nil }
                builtinYOffset = y
                i += 2
            case "--anchor":
                guard i + 1 < rest.count else { return nil }
                anchor = parsePoint(rest[i + 1])
                i += 2
            case "--key-anchor":
                guard i + 1 < rest.count else { return nil }
                keyAnchor = UInt32(rest[i + 1].trimmingCharacters(in: .whitespaces))
                i += 2
            case "--threshold":
                guard i + 1 < rest.count, let t = Double(rest[i + 1]), t.isFinite, t >= 0 else { return nil }
                threshold = t
                i += 2
            default:
                positional.append(rest[i])
                i += 1
            }
        }
        guard positional.count <= 1 else { return nil }
        var windowId: Int? = nil
        if let rawId = positional.first {
            guard let id = Int(rawId), id > 0 else { return nil }
            windowId = id
        }
        return .center(
            windowId: windowId,
            expectedDisplay: expectedDisplay,
            force: force,
            printOnly: printOnly,
            builtinUUID: builtinUUID,
            builtinYOffset: builtinYOffset,
            anchor: anchor,
            keyAnchor: keyAnchor,
            threshold: threshold
        )
    case "ok", "move":
        var anchor: Point? = nil
        var keyAnchor: UInt32? = nil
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
            case "--key-anchor":
                guard i + 1 < rest.count else { return nil }
                // Ignore empty/malformed key-anchor instead of crashing callers.
                keyAnchor = UInt32(rest[i + 1].trimmingCharacters(in: .whitespaces))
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
            return positional.isEmpty ? .ok(anchor: anchor, keyAnchor: keyAnchor, threshold: threshold, buttonsOnly: buttonsOnly) : nil
        } else {
            guard positional.count == 1, let target = parsePoint(positional[0]) else { return nil }
            return .move(target: target, ifOk: ifOk, anchor: anchor, keyAnchor: keyAnchor, threshold: threshold)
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
    let idle = GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 5.0, secondsSinceTrigger: 0.1)
    check("same position allowed", shouldAllowCentering(snapshot: idle, anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("small jitter (14 px) allowed", shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 410, y: 310), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.01, secondsSinceTrigger: 0.1), anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("exact threshold (20 px) suppressed", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 420, y: 300), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.5, secondsSinceTrigger: 0.1), anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("large move (150 px) suppressed even after stopping", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 550, y: 300), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.8, secondsSinceTrigger: 0.9), anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("negative display move suppressed", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: -1200, y: 720), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.1, secondsSinceTrigger: 0.2), anchor: Point(x: -1280, y: 720), keyAnchor: 500, threshold: 20))

    // Keyboard keyDown guard (e.g. cmd+tab / alt+tab before centring)
    check("keyDown unchanged allowed", shouldAllowCentering(snapshot: idle, anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("keyDown incremented suppresses with anchor", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 501, secondsSinceMouseMove: 5.0, secondsSinceTrigger: 0.01), anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("keyDown incremented suppresses without mouse anchor", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 501, secondsSinceMouseMove: 5.0, secondsSinceTrigger: 0.01), anchor: nil, keyAnchor: 500, threshold: 20))
    check("nil keyAnchor ignores keyDown count", shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 999, secondsSinceMouseMove: 5.0, secondsSinceTrigger: 0.1), anchor: Point(x: 400, y: 300), keyAnchor: nil, threshold: 20))

    // Button-held always suppresses
    let held = GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: true, keyDownCount: 500, secondsSinceMouseMove: 10.0, secondsSinceTrigger: 0.05)
    check("button down suppresses with anchor", !shouldAllowCentering(snapshot: held, anchor: Point(x: 400, y: 300), keyAnchor: 500, threshold: 20))
    check("button down suppresses without anchor", !shouldAllowCentering(snapshot: held, anchor: nil, keyAnchor: nil, threshold: 20))

    // No-anchor HID-timer fallback
    check("fallback allows when mouse moved before hotkey", shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.25, secondsSinceTrigger: 0.08), anchor: nil, keyAnchor: nil, threshold: 20))
    check("fallback suppresses when mouse moved after hotkey", !shouldAllowCentering(snapshot: GuardSnapshot(currentPos: Point(x: 400, y: 300), anyButtonDown: false, keyDownCount: 500, secondsSinceMouseMove: 0.05, secondsSinceTrigger: 0.25), anchor: nil, keyAnchor: nil, threshold: 20))

    // Argument parsing
    check("args pos", parseArgs(["pos"]) == .pos)
    check("args keys", parseArgs(["keys"]) == .keys)
    check("args state", parseArgs(["state"]) == .state)
    check("args nudge", parseArgs(["nudge"]) == .nudge)
    check("nudge offset point", nudgeOffsetPoint(Point(x: 400, y: 300)) == Point(x: 400, y: 301))
    check("args ok default", parseArgs(["ok"]) == .ok(anchor: nil, keyAnchor: nil, threshold: defaultThreshold, buttonsOnly: false))
    check("args ok buttons-only", parseArgs(["ok", "--buttons-only"]) == .ok(anchor: nil, keyAnchor: nil, threshold: defaultThreshold, buttonsOnly: true))
    check("args ok anchor+key+threshold", parseArgs(["ok", "--anchor", "-100,200", "--key-anchor", "42", "--threshold", "15"]) == .ok(anchor: Point(x: -100, y: 200), keyAnchor: 42, threshold: 15, buttonsOnly: false))
    check("args ok empty key-anchor ignored", parseArgs(["ok", "--key-anchor", ""]) == .ok(anchor: nil, keyAnchor: nil, threshold: defaultThreshold, buttonsOnly: false))
    check("args move if-ok+key", parseArgs(["move", "--if-ok", "--anchor", "10,20", "--key-anchor", "77", "1280,720"]) == .move(target: Point(x: 1280, y: 720), ifOk: true, anchor: Point(x: 10, y: 20), keyAnchor: 77, threshold: defaultThreshold))
    check("args move force", parseArgs(["move", "-1280,720"]) == .move(target: Point(x: -1280, y: 720), ifOk: false, anchor: nil, keyAnchor: nil, threshold: defaultThreshold))
    check("args push default", parseArgs(["push", "left", "0,720"]) == .push(direction: .left, target: Point(x: 0, y: 720), steps: 5, delta: 15, intervalMs: 40))
    check("args push custom", parseArgs(["push", "top", "--steps", "6", "--delta", "20", "--interval", "30", "1650,0"]) == .push(direction: .top, target: Point(x: 1650, y: 0), steps: 6, delta: 20, intervalMs: 30))
    check("args center force", parseArgs(["center", "--force"]) == .center(windowId: nil, expectedDisplay: nil, force: true, printOnly: false, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: defaultBuiltinDisplayYOffset, anchor: nil, keyAnchor: nil, threshold: defaultThreshold))
    check("args center full", parseArgs(["center", "--display", "2", "--print", "--y-offset", "19", "806"]) == .center(windowId: 806, expectedDisplay: 2, force: false, printOnly: true, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19, anchor: nil, keyAnchor: nil, threshold: defaultThreshold))
    check("args bad rejected", parseArgs(["bad"]) == nil && parseArgs(["move"]) == nil && parseArgs(["ok", "--if-ok"]) == nil && parseArgs(["move", "--buttons-only", "0,0"]) == nil && parseArgs(["keys", "extra"]) == nil && parseArgs(["nudge", "extra"]) == nil && parseArgs(["push", "diag", "0,0"]) == nil && parseArgs(["push", "left", "--steps", "0", "0,0"]) == nil && parseArgs(["center", "--display", "0"]) == nil && parseArgs(["center", "notanid"]) == nil)

    // Center resolution (normal, Quick Look 0x0, stale frame, --display, missing id, built-in offset, negative-X)
    let extDisp = YabaiDisplay(uuid: "EXT-UUID", frame: YabaiFrame(x: 0, y: 0, w: 2560, h: 1440))
    let builtinDisp = YabaiDisplay(uuid: defaultBuiltinDisplayUUID, frame: YabaiFrame(x: 2560, y: 0, w: 1800, h: 1169))
    let leftExtDisp = YabaiDisplay(uuid: "LEFT-UUID", frame: YabaiFrame(x: -2560, y: 0, w: 2560, h: 1440))
    let dispMap: [Int: YabaiDisplay] = [1: extDisp, 2: builtinDisp, 3: leftExtDisp]
    let fetchDisp: (Int?) -> YabaiDisplay? = { idx in dispMap[idx ?? 1] }

    check("center normal window", resolveCenterTarget(
        windowId: nil, expectedDisplay: nil, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in YabaiWindow(frame: YabaiFrame(x: 100, y: 200, w: 800, h: 600), display: 1) },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: 500, y: 500)))

    check("center Quick Look 0x0 -> display centre", resolveCenterTarget(
        windowId: nil, expectedDisplay: nil, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in YabaiWindow(frame: YabaiFrame(x: 0, y: 0, w: 0, h: 0), display: 1) },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: 1280, y: 720)))

    check("center stale frame -> window display centre with builtin offset", resolveCenterTarget(
        windowId: nil, expectedDisplay: nil, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in YabaiWindow(frame: YabaiFrame(x: 0, y: 0, w: 2560, h: 1440), display: 2) },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: 3460, y: 603)))

    check("center --display overrides stale .display", resolveCenterTarget(
        windowId: 503, expectedDisplay: 2, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in YabaiWindow(frame: YabaiFrame(x: 0, y: 0, w: 2560, h: 1440), display: 1) },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: 3460, y: 603)))

    check("center explicit missing window -> missingWindow", resolveCenterTarget(
        windowId: 99999, expectedDisplay: nil, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in nil },
        fetchDisplay: fetchDisp
    ) == .missingWindow)

    check("center empty space -> focused display centre", resolveCenterTarget(
        windowId: nil, expectedDisplay: nil, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in nil },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: 1280, y: 720)))

    check("center negative-X external display", resolveCenterTarget(
        windowId: nil, expectedDisplay: 3, builtinUUID: defaultBuiltinDisplayUUID, builtinYOffset: 19,
        fetchWindow: { _ in nil },
        fetchDisplay: fetchDisp
    ) == .move(Point(x: -1280, y: 720)))

    // Edge push deltas & early-abort on user takeover
    check("edgeDelta left", edgeDelta(direction: .left, magnitude: 15) == (-15, 0))
    check("edgeDelta right", edgeDelta(direction: .right, magnitude: 15) == (15, 0))
    check("edgeDelta top", edgeDelta(direction: .top, magnitude: 20) == (0, -20))
    check("edgeDelta bottom", edgeDelta(direction: .bottom, magnitude: 20) == (0, 20))
    let edge = Point(x: 0, y: 720)
    check("push stays on exact target", !shouldAbortPush(currentPos: edge, parkedAt: edge, anyButtonDown: false))
    check("push tolerates tiny jitter/clamping (3 px)", !shouldAbortPush(currentPos: Point(x: 3, y: 720), parkedAt: edge, anyButtonDown: false))
    check("push tolerates exact boundary (5 px)", !shouldAbortPush(currentPos: Point(x: 5, y: 720), parkedAt: edge, anyButtonDown: false))
    check("push aborts on horizontal move (6 px)", shouldAbortPush(currentPos: Point(x: 6, y: 720), parkedAt: edge, anyButtonDown: false))
    check("push aborts on vertical Dock move (12 px)", shouldAbortPush(currentPos: Point(x: 0, y: 708), parkedAt: edge, anyButtonDown: false))
    check("push aborts on button down at target", shouldAbortPush(currentPos: edge, parkedAt: edge, anyButtonDown: true))
    check("push continues if currentPos nil and no button", !shouldAbortPush(currentPos: nil, parkedAt: edge, anyButtonDown: false))

    print("mouse_guard --self-test: \(passed)/\(passed + failed) passed")
    return failed == 0 ? 0 : 1
}

guard let cmd = parseArgs(Array(CommandLine.arguments.dropFirst())) else {
    fputs("usage: mouse_guard pos | keys | state | nudge | ok [--buttons-only] [--anchor X,Y] [--key-anchor K] [--threshold N] | move [--if-ok] [--anchor X,Y] [--key-anchor K] [--threshold N] X,Y | center [--force] [--print] [--display N] [--builtin-uuid U] [--y-offset P] [--anchor X,Y] [--key-anchor K] [--threshold N] [window_id] | push <left|right|top|bottom> [--steps N] [--delta D] [--interval MS] X,Y | --self-test\n", stderr)
    exit(2)
}

switch cmd {
case .pos:
    guard let p = currentCursorPoint() else { exit(1) }
    print(formatPoint(p))
    exit(0)
case .keys:
    print(currentKeyDownCount())
    exit(0)
case .state:
    guard let p = currentCursorPoint() else { exit(1) }
    print("\(formatPoint(p)) \(currentKeyDownCount())")
    exit(0)
case let .ok(anchor, keyAnchor, threshold, buttonsOnly):
    if buttonsOnly {
        exit(isAnyMouseButtonDown() ? 1 : 0)
    }
    exit(shouldAllowCentering(snapshot: liveSnapshot(), anchor: anchor, keyAnchor: keyAnchor, threshold: threshold) ? 0 : 1)
case let .move(target, ifOk, anchor, keyAnchor, threshold):
    if ifOk && !shouldAllowCentering(snapshot: liveSnapshot(), anchor: anchor, keyAnchor: keyAnchor, threshold: threshold) {
        exit(1)
    }
    moveCursor(to: target)
    exit(0)
case .nudge:
    exit(nudgeCursor() ? 0 : 1)
case let .center(windowId, expectedDisplay, force, printOnly, builtinUUID, builtinYOffset, anchor, keyAnchor, threshold):
    let outcome = resolveCenterTarget(
        windowId: windowId,
        expectedDisplay: expectedDisplay,
        builtinUUID: builtinUUID,
        builtinYOffset: builtinYOffset,
        fetchWindow: fetchLiveWindow,
        fetchDisplay: fetchLiveDisplay
    )
    switch outcome {
    case .missingWindow:
        exit(1)
    case .noTarget:
        exit(0)
    case let .move(target):
        if printOnly {
            print(formatPoint(target))
            exit(0)
        }
        if !force && !shouldAllowCentering(snapshot: liveSnapshot(), anchor: anchor, keyAnchor: keyAnchor, threshold: threshold) {
            exit(1)
        }
        moveCursor(to: target)
        exit(0)
    }
case let .push(direction, target, steps, delta, intervalMs):
    exit(pushEdge(to: target, direction: direction, steps: steps, delta: delta, intervalMs: intervalMs) ? 0 : 1)
case .selfTest:
    exit(runSelfTest())
}

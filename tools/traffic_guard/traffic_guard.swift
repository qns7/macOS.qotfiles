// ─────────────────────────────────────────────────────────────────────────────
// traffic_guard — permanently deactivate the yellow (minimise) and green
//                 (fullscreen / zoom) traffic-light buttons on every window.
//
// Why a tiny standalone Swift CGEventTap + Accessibility launch agent:
//   • macOS renders traffic lights per-process inside AppKit's NSThemeFrame
//     and exposes AXEnabled as read-only externally; intercepting clicks at
//     the session event tap is the same public-API mechanism used by utilities
//     like Vorssaint, with zero code injection or SIP/AMFI hacks.
//   • On leftMouseDown, queries AXUIElementCopyElementAtPosition (~0.1–0.4 ms
//     with a tight 50 ms timeout so a hung app can never stall input).
//   • Swallows leftMouseDown (plus matching leftMouseDragged / leftMouseUp)
//     whenever the hit element is AXMinimizeButton (yellow),
//     AXFullScreenButton (green), or AXZoomButton (green on non-fullscreen
//     windows such as System Settings). Leaves AXCloseButton (red) untouched.
//   • Works on focused and unfocused windows, native fullscreen titlebars,
//     Electron/Chromium/AppKit/SwiftUI apps, and multi-display setups.
//   • Re-enables the tap automatically on timeout, user-input disable, wake,
//     or screen unlock; if Accessibility is not yet granted at launch, polls
//     quietly until granted instead of crash-looping under launchd.
//
// Built by:   install.sh (swiftc -O, signed com.q.traffic_guard)
// Started by: launchagents/com.q.traffic_guard.plist (KeepAlive)
// ─────────────────────────────────────────────────────────────────────────────
import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

let defaultTimeoutMs = 50
let minTimeoutMs = 10
let maxTimeoutMs = 1000

// ── button classification (pure, unit-tested) ────────────────────────────────

enum TrafficButtonKind: String, Equatable {
    case minimize = "AXMinimizeButton"
    case fullScreen = "AXFullScreenButton"
    case zoom = "AXZoomButton"
}

struct ElementSample: Equatable {
    let role: String?
    let subrole: String?
}

func classifyTrafficButton(role: String?, subrole: String?) -> TrafficButtonKind? {
    guard let subrole = subrole, let kind = TrafficButtonKind(rawValue: subrole) else {
        return nil
    }
    if let role = role, role != (kAXButtonRole as String) {
        return nil
    }
    return kind
}

// Normal clicks on text, groups, links, buttons, or windows never need parent
// walking. Only walk up if hit-testing landed on an inner glyph/label without
// its own subrole (e.g. a custom button exposing an AXImage child).
func shouldWalkParent(role: String?, subrole: String?) -> Bool {
    guard subrole == nil, let role = role else { return false }
    return role == (kAXImageRole as String)
        || role == (kAXStaticTextRole as String)
        || role == (kAXUnknownRole as String)
}

func isBoundaryRole(_ role: String?) -> Bool {
    guard let role = role else { return false }
    return role == (kAXWindowRole as String) || role == (kAXApplicationRole as String)
}

func findBlockedButton(in chain: [ElementSample], maxParentHops: Int = 2) -> TrafficButtonKind? {
    guard let first = chain.first else { return nil }
    if let kind = classifyTrafficButton(role: first.role, subrole: first.subrole) {
        return kind
    }
    guard shouldWalkParent(role: first.role, subrole: first.subrole) else {
        return nil
    }
    let limit = min(chain.count - 1, maxParentHops)
    guard limit >= 1 else { return nil }
    for idx in 1...limit {
        let item = chain[idx]
        if let kind = classifyTrafficButton(role: item.role, subrole: item.subrole) {
            return kind
        }
        if isBoundaryRole(item.role) {
            return nil
        }
    }
    return nil
}

// ── event-tap state machine (pure, unit-tested) ──────────────────────────────

struct BlockedHit: Equatable {
    let kind: TrafficButtonKind
    let appName: String?
    let pid: pid_t
}

enum TapEvent: Equatable {
    case leftMouseDown(x: Double, y: Double)
    case leftMouseDragged(x: Double, y: Double)
    case leftMouseUp(x: Double, y: Double)
    case tapDisabledByTimeout
    case tapDisabledByUserInput
    case other
}

enum TapDecision: Equatable {
    case passThrough
    case swallow
    case reenableTap
}

final class TrafficGuardEngine {
    let dryRun: Bool
    let quiet: Bool
    private let probeAt: (Double, Double) -> BlockedHit?
    private let log: (String) -> Void

    private(set) var isSwallowingLeftClick = false
    private(set) var blockedCount: UInt64 = 0
    private(set) var reenableCount: UInt64 = 0

    init(
        dryRun: Bool,
        quiet: Bool,
        probeAt: @escaping (Double, Double) -> BlockedHit?,
        log: @escaping (String) -> Void
    ) {
        self.dryRun = dryRun
        self.quiet = quiet
        self.probeAt = probeAt
        self.log = log
    }

    func handle(_ event: TapEvent) -> TapDecision {
        switch event {
        case .tapDisabledByTimeout:
            isSwallowingLeftClick = false
            reenableCount += 1
            log("event tap disabled by timeout — re-enabling")
            return .reenableTap

        case .tapDisabledByUserInput:
            isSwallowingLeftClick = false
            reenableCount += 1
            log("event tap disabled by user input — re-enabling")
            return .reenableTap

        case let .leftMouseDown(x, y):
            if let hit = probeAt(x, y) {
                blockedCount += 1
                let owner = hit.appName ?? "pid \(hit.pid)"
                if dryRun {
                    isSwallowingLeftClick = false
                    log("DRY-RUN: would block \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                    return .passThrough
                }
                isSwallowingLeftClick = true
                if !quiet {
                    log("blocked \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                }
                return .swallow
            }
            isSwallowingLeftClick = false
            return .passThrough

        case .leftMouseDragged:
            return isSwallowingLeftClick ? .swallow : .passThrough

        case .leftMouseUp:
            if isSwallowingLeftClick {
                isSwallowingLeftClick = false
                return .swallow
            }
            return .passThrough

        case .other:
            return .passThrough
        }
    }
}

// ── CLI parsing (pure, unit-tested) ──────────────────────────────────────────

struct RunConfig: Equatable {
    var dryRun = false
    var quiet = false
    var timeoutMs = defaultTimeoutMs
}

enum Command: Equatable {
    case run(RunConfig)
    case status
    case selfTest
    case help
}

func parseArgs(_ args: [String]) -> Command? {
    var config = RunConfig()
    var i = 0
    while i < args.count {
        switch args[i] {
        case "--dry-run":
            config.dryRun = true
            i += 1
        case "--quiet":
            config.quiet = true
            i += 1
        case "--timeout":
            guard i + 1 < args.count,
                  let ms = Int(args[i + 1]),
                  ms >= minTimeoutMs, ms <= maxTimeoutMs else {
                return nil
            }
            config.timeoutMs = ms
            i += 2
        case "--status":
            return args.count == 1 ? .status : nil
        case "--self-test":
            return args.count == 1 ? .selfTest : nil
        case "--help", "-h":
            return args.count == 1 ? .help : nil
        default:
            return nil
        }
    }
    return .run(config)
}

func printUsage() {
    print("""
    Usage: traffic_guard [options]
      --dry-run         log matching yellow/green clicks without blocking them
      --quiet           suppress per-click log lines
      --timeout <ms>    AX hit-test timeout in ms (\(minTimeoutMs)–\(maxTimeoutMs), default \(defaultTimeoutMs))
      --status          print Accessibility trust status and exit (0 trusted, 1 not)
      --self-test       run built-in unit tests and exit
      --help            show this help
    """)
}

// ── logging ──────────────────────────────────────────────────────────────────

let logDateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    return f
}()

func logLine(_ msg: String) {
    print("[\(logDateFormatter.string(from: Date()))] \(msg)")
}

// ── self-test suite (--self-test) ────────────────────────────────────────────

func runSelfTests() -> Int32 {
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

    // 1. Subrole / role classification
    check("yellow AXMinimizeButton blocked", classifyTrafficButton(role: "AXButton", subrole: "AXMinimizeButton") == .minimize)
    check("green AXFullScreenButton blocked", classifyTrafficButton(role: "AXButton", subrole: "AXFullScreenButton") == .fullScreen)
    check("green AXZoomButton blocked", classifyTrafficButton(role: "AXButton", subrole: "AXZoomButton") == .zoom)
    check("nil role with blocked subrole allowed", classifyTrafficButton(role: nil, subrole: "AXMinimizeButton") == .minimize)
    check("red AXCloseButton untouched", classifyTrafficButton(role: "AXButton", subrole: "AXCloseButton") == nil)
    check("toolbar button untouched", classifyTrafficButton(role: "AXButton", subrole: "AXToolbarButton") == nil)
    check("regular button untouched", classifyTrafficButton(role: "AXButton", subrole: nil) == nil)
    check("non-button role with subrole rejected", classifyTrafficButton(role: "AXWindow", subrole: "AXZoomButton") == nil)

    // 2. Parent-walk gating & chain lookup
    check("normal group does not walk parent", !shouldWalkParent(role: "AXGroup", subrole: nil))
    check("normal button does not walk parent", !shouldWalkParent(role: "AXButton", subrole: nil))
    check("web area does not walk parent", !shouldWalkParent(role: "AXWebArea", subrole: nil))
    check("close button does not walk parent", !shouldWalkParent(role: "AXImage", subrole: "AXCloseButton"))
    check("AXImage without subrole walks parent", shouldWalkParent(role: "AXImage", subrole: nil))
    check("direct hit on AXMinimizeButton", findBlockedButton(in: [ElementSample(role: "AXButton", subrole: "AXMinimizeButton")]) == .minimize)
    check("AXImage child of AXFullScreenButton caught", findBlockedButton(in: [
        ElementSample(role: "AXImage", subrole: nil),
        ElementSample(role: "AXButton", subrole: "AXFullScreenButton"),
    ]) == .fullScreen)
    check("AXImage child of AXCloseButton untouched", findBlockedButton(in: [
        ElementSample(role: "AXImage", subrole: nil),
        ElementSample(role: "AXButton", subrole: "AXCloseButton"),
    ]) == nil)
    check("walk stops at AXWindow boundary", findBlockedButton(in: [
        ElementSample(role: "AXImage", subrole: nil),
        ElementSample(role: "AXWindow", subrole: "AXStandardWindow"),
        ElementSample(role: "AXButton", subrole: "AXMinimizeButton"),
    ]) == nil)
    check("walk respects maxParentHops", findBlockedButton(in: [
        ElementSample(role: "AXImage", subrole: nil),
        ElementSample(role: "AXGroup", subrole: nil),
        ElementSample(role: "AXGroup", subrole: nil),
        ElementSample(role: "AXButton", subrole: "AXZoomButton"),
    ], maxParentHops: 2) == nil)

    // 3. Engine: normal click passes through with zero drag/up probe calls
    do {
        var probeCalls = 0
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { _, _ in
            probeCalls += 1
            return nil
        }, log: { logs.append($0) })

        check("normal mouseDown passes", eng.handle(.leftMouseDown(x: 500, y: 400)) == .passThrough)
        check("normal mouseDragged passes", eng.handle(.leftMouseDragged(x: 520, y: 410)) == .passThrough)
        check("normal mouseUp passes", eng.handle(.leftMouseUp(x: 520, y: 410)) == .passThrough)
        check("probe called only on mouseDown", probeCalls == 1)
        check("normal click logs nothing", logs.isEmpty)
        check("blockedCount stays 0", eng.blockedCount == 0)
    }

    // 4. Engine: blocked click swallows down + drag + up, then next normal click passes
    do {
        var probeCalls = 0
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { x, _ in
            probeCalls += 1
            return x < 100 ? BlockedHit(kind: .minimize, appName: "Finder", pid: 42) : nil
        }, log: { logs.append($0) })

        check("blocked mouseDown swallowed", eng.handle(.leftMouseDown(x: 41, y: 56)) == .swallow)
        check("isSwallowingLeftClick set", eng.isSwallowingLeftClick)
        check("drag during blocked click swallowed", eng.handle(.leftMouseDragged(x: 43, y: 58)) == .swallow)
        check("up after blocked click swallowed", eng.handle(.leftMouseUp(x: 43, y: 58)) == .swallow)
        check("isSwallowingLeftClick cleared on up", !eng.isSwallowingLeftClick)
        check("probe not called on drag/up", probeCalls == 1)
        check("subsequent normal click passes", eng.handle(.leftMouseDown(x: 400, y: 400)) == .passThrough)
        check("blocked click logged with app name", logs.count == 1 && logs[0].contains("AXMinimizeButton") && logs[0].contains("Finder"))
        check("blockedCount incremented", eng.blockedCount == 1)
    }

    // 5. Engine: tap disable clears swallow state and requests re-enable
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { _, _ in
            BlockedHit(kind: .fullScreen, appName: "Antigravity", pid: 99)
        }, log: { logs.append($0) })

        check("start swallow", eng.handle(.leftMouseDown(x: 57, y: 49)) == .swallow)
        check("timeout requests reenable", eng.handle(.tapDisabledByTimeout) == .reenableTap)
        check("swallow state reset on timeout", !eng.isSwallowingLeftClick)
        check("stray mouseUp after timeout passes", eng.handle(.leftMouseUp(x: 57, y: 49)) == .passThrough)
        check("user-input disable requests reenable", eng.handle(.tapDisabledByUserInput) == .reenableTap)
        check("reenableCount tracked", eng.reenableCount == 2)
    }

    // 6. Engine: dry-run logs without swallowing
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: true, quiet: true, probeAt: { _, _ in
            BlockedHit(kind: .zoom, appName: "System Settings", pid: 77)
        }, log: { logs.append($0) })

        check("dry-run passes mouseDown", eng.handle(.leftMouseDown(x: 64, y: 56)) == .passThrough)
        check("dry-run does not arm swallow", !eng.isSwallowingLeftClick)
        check("dry-run passes mouseUp", eng.handle(.leftMouseUp(x: 64, y: 56)) == .passThrough)
        check("dry-run logs even with --quiet", logs.count == 1 && logs[0].contains("DRY-RUN") && logs[0].contains("AXZoomButton"))
    }

    // 7. Engine: quiet suppresses normal blocked-click log lines
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: true, probeAt: { _, _ in
            BlockedHit(kind: .minimize, appName: nil, pid: 12)
        }, log: { logs.append($0) })

        check("quiet still swallows", eng.handle(.leftMouseDown(x: 41, y: 56)) == .swallow)
        check("quiet suppresses click log", logs.isEmpty)
        check("back-to-back mouseDown without mouseUp re-evaluates", eng.handle(.leftMouseDown(x: 41, y: 56)) == .swallow && eng.blockedCount == 2)
    }

    // 8. CLI parsing
    check("args default", parseArgs([]) == .run(RunConfig(dryRun: false, quiet: false, timeoutMs: 50)))
    check("args dry-run quiet timeout", parseArgs(["--dry-run", "--quiet", "--timeout", "100"]) == .run(RunConfig(dryRun: true, quiet: true, timeoutMs: 100)))
    check("args status", parseArgs(["--status"]) == .status)
    check("args self-test", parseArgs(["--self-test"]) == .selfTest)
    check("args help", parseArgs(["--help"]) == .help && parseArgs(["-h"]) == .help)
    check("args invalid rejected",
        parseArgs(["--bad"]) == nil
        && parseArgs(["--timeout"]) == nil
        && parseArgs(["--timeout", "5"]) == nil
        && parseArgs(["--timeout", "5000"]) == nil
        && parseArgs(["--status", "--quiet"]) == nil
        && parseArgs(["--self-test", "--dry-run"]) == nil
    )

    print("ok    traffic_guard --self-test: \(passed)/\(passed + failed) passed")
    return failed == 0 ? 0 : 1
}

// ── live Accessibility probe ─────────────────────────────────────────────────

final class LiveAccessibilityProbe {
    private let systemWide: AXUIElement
    private let timeoutSeconds: Float

    init(timeoutMs: Int) {
        self.systemWide = AXUIElementCreateSystemWide()
        self.timeoutSeconds = Float(timeoutMs) / 1000.0
        AXUIElementSetMessagingTimeout(self.systemWide, self.timeoutSeconds)
    }

    private func copyStringAttribute(_ element: AXUIElement, _ attr: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attr as CFString, &value) == .success else {
            return nil
        }
        return value as? String
    }

    private func copyParent(_ element: AXUIElement) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXParentAttribute as CFString, &value) == .success,
              let ref = value,
              CFGetTypeID(ref) == AXUIElementGetTypeID() else {
            return nil
        }
        let parent = unsafeBitCast(ref, to: AXUIElement.self)
        AXUIElementSetMessagingTimeout(parent, timeoutSeconds)
        return parent
    }

    private func hitInfo(element: AXUIElement, kind: TrafficButtonKind) -> BlockedHit {
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        let appName = pid > 0 ? NSRunningApplication(processIdentifier: pid)?.localizedName : nil
        return BlockedHit(kind: kind, appName: appName, pid: pid)
    }

    func probe(x: Double, y: Double) -> BlockedHit? {
        var rawHit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemWide, Float(x), Float(y), &rawHit) == .success,
              let el = rawHit else {
            return nil
        }
        AXUIElementSetMessagingTimeout(el, timeoutSeconds)

        // Fast path: read AXSubrole first. Most UI clicks either have a
        // non-matching subrole (1 IPC call) or no subrole at all.
        let subrole = copyStringAttribute(el, kAXSubroleAttribute)
        if let sub = subrole {
            guard TrafficButtonKind(rawValue: sub) != nil else {
                return nil
            }
            let role = copyStringAttribute(el, kAXRoleAttribute)
            if let kind = classifyTrafficButton(role: role, subrole: sub) {
                return hitInfo(element: el, kind: kind)
            }
            return nil
        }

        let role = copyStringAttribute(el, kAXRoleAttribute)
        guard shouldWalkParent(role: role, subrole: nil) else {
            return nil
        }

        var current = el
        for _ in 0..<2 {
            guard let parent = copyParent(current) else { return nil }
            let pSub = copyStringAttribute(parent, kAXSubroleAttribute)
            let pRole = copyStringAttribute(parent, kAXRoleAttribute)
            if let kind = classifyTrafficButton(role: pRole, subrole: pSub) {
                return hitInfo(element: parent, kind: kind)
            }
            if isBoundaryRole(pRole) {
                return nil
            }
            current = parent
        }
        return nil
    }
}

// ── live event tap runtime ───────────────────────────────────────────────────

final class TrafficGuardRuntime {
    let engine: TrafficGuardEngine
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTimer: Timer?
    private var loggedUntrusted = false

    init(engine: TrafficGuardEngine) {
        self.engine = engine
    }

    func start() {
        tryAttachTap()
        if eventTap == nil {
            retryTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
                self?.tryAttachTap()
            }
        }
    }

    func ensureEnabled(reason: String) {
        guard let tap = eventTap else {
            tryAttachTap()
            return
        }
        if !CGEvent.tapIsEnabled(tap: tap) {
            CGEvent.tapEnable(tap: tap, enable: true)
            logLine("event tap was disabled on \(reason) — re-enabled")
        }
    }

    func stop() {
        retryTimer?.invalidate()
        retryTimer = nil
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let src = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes)
            runLoopSource = nil
        }
        eventTap = nil
    }

    private func tryAttachTap() {
        guard eventTap == nil else { return }

        guard AXIsProcessTrusted() else {
            if !loggedUntrusted {
                loggedUntrusted = true
                logLine(
                    "WARNING: Accessibility not granted — add this binary in " +
                    "System Settings -> Privacy & Security -> Accessibility " +
                    "(waiting until granted)"
                )
            }
            return
        }

        let mask: CGEventMask =
            (1 << CGEventType.leftMouseDown.rawValue)
            | (1 << CGEventType.leftMouseDragged.rawValue)
            | (1 << CGEventType.leftMouseUp.rawValue)

        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let callback: CGEventTapCallBack = { _, type, event, userInfo in
            guard let userInfo = userInfo else {
                return Unmanaged.passUnretained(event)
            }
            let rt = Unmanaged<TrafficGuardRuntime>.fromOpaque(userInfo).takeUnretainedValue()
            return rt.handleRawEvent(type: type, event: event)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: refcon
        ) else {
            if !loggedUntrusted {
                loggedUntrusted = true
                logLine("WARNING: CGEvent.tapCreate failed — waiting to retry")
            }
            return
        }

        guard let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            logLine("ERROR: CFMachPortCreateRunLoopSource failed")
            return
        }

        eventTap = tap
        runLoopSource = src
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        retryTimer?.invalidate()
        retryTimer = nil
        loggedUntrusted = false
        logLine("event tap active — blocking yellow (AXMinimizeButton) and green (AXFullScreenButton / AXZoomButton)")
    }

    private func handleRawEvent(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let tapEvent: TapEvent
        switch type {
        case .leftMouseDown:
            let loc = event.location
            tapEvent = .leftMouseDown(x: Double(loc.x), y: Double(loc.y))
        case .leftMouseDragged:
            let loc = event.location
            tapEvent = .leftMouseDragged(x: Double(loc.x), y: Double(loc.y))
        case .leftMouseUp:
            let loc = event.location
            tapEvent = .leftMouseUp(x: Double(loc.x), y: Double(loc.y))
        case .tapDisabledByTimeout:
            tapEvent = .tapDisabledByTimeout
        case .tapDisabledByUserInput:
            tapEvent = .tapDisabledByUserInput
        default:
            tapEvent = .other
        }

        switch engine.handle(tapEvent) {
        case .passThrough:
            return Unmanaged.passUnretained(event)
        case .swallow:
            return nil
        case .reenableTap:
            if let tap = eventTap {
                CGEvent.tapEnable(tap: tap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }
    }
}

// ── entry point ──────────────────────────────────────────────────────────────

setbuf(stdout, nil)
setbuf(stderr, nil)

guard let command = parseArgs(Array(CommandLine.arguments.dropFirst())) else {
    printUsage()
    exit(2)
}

switch command {
case .help:
    printUsage()
    exit(0)
case .selfTest:
    exit(runSelfTests())
case .status:
    let trusted = AXIsProcessTrusted()
    print("accessibility=\(trusted)")
    exit(trusted ? 0 : 1)
case let .run(config):
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)

    let probe = LiveAccessibilityProbe(timeoutMs: config.timeoutMs)
    let engine = TrafficGuardEngine(
        dryRun: config.dryRun,
        quiet: config.quiet,
        probeAt: { x, y in probe.probe(x: x, y: y) },
        log: logLine
    )
    let runtime = TrafficGuardRuntime(engine: engine)

    logLine("started (dryRun=\(config.dryRun), quiet=\(config.quiet), timeout=\(config.timeoutMs)ms, accessibility=\(AXIsProcessTrusted()))")
    runtime.start()

    let wsCenter = NSWorkspace.shared.notificationCenter
    wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
        runtime.ensureEnabled(reason: "wake")
    }
    let distCenter = DistributedNotificationCenter.default()
    distCenter.addObserver(forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { _ in
        runtime.ensureEnabled(reason: "screen unlock")
    }

    signal(SIGTERM, SIG_IGN)
    signal(SIGINT, SIG_IGN)
    let sigSources = [SIGTERM, SIGINT].map { sig -> DispatchSourceSignal in
        let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
        src.setEventHandler {
            logLine("stopping (signal \(sig), blocked=\(engine.blockedCount))")
            runtime.stop()
            exit(0)
        }
        src.resume()
        return src
    }
    _ = sigSources

    app.run()
}

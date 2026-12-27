// ─────────────────────────────────────────────────────────────────────────────
// traffic_guard — override the yellow (minimise) and green (fullscreen / zoom)
//                 traffic-light buttons on every window.
//
// Behaviour:
//   • Yellow button (AXMinimizeButton): permanently deactivated; clicking it
//     swallows the click and flashes a tiny non-activating "deactivated" pill
//     right beneath the button.
//   • Green button (AXFullScreenButton / AXZoomButton): clicking it swallows
//     native fullscreen / zoom and toggles macOS's native green-button
//     dropdown menu immediately (opens via AXShowMenu on first click; detects
//     an open ThemeWidgetControlViewService / layer-101 popup live via
//     CGWindowList and dismisses it cleanly with Escape on a second click).
//     If a window does not offer AXShowMenu (e.g. certain dialogs or
//     fullscreen chrome), falls back to the "deactivated" pill.
//   • Red button (AXCloseButton): completely untouched.
//
// Why a tiny standalone Swift CGEventTap + Accessibility launch agent:
//   • macOS renders traffic lights per-process inside AppKit's NSThemeFrame
//     and exposes AXEnabled as read-only externally; intercepting clicks at
//     the session event tap is the same public-API mechanism used by utilities
//     like Vorssaint, with zero code injection or SIP/AMFI hacks.
//   • On leftMouseDown, queries AXUIElementCopyElementAtPosition (~0.1–0.4 ms
//     with a tight 50 ms timeout so a hung app can never stall input).
//   • Triggers AXShowMenu asynchronously on leftMouseUp (once hardware button
//     state is released and within 28 pt of mouseDown) off the main/tap thread
//     so the CGEventTap never blocks or times out.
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
let greenClickReleaseTolerance = 28.0
let zoomMenuServiceOwner = "ThemeWidgetControlViewService"
let popupMenuWindowLayer = 101
let escapeKeyCode: CGKeyCode = 53

// ── geometry & toast placement (pure, unit-tested) ───────────────────────────

struct QuartzRect: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

struct CocoaRect: Equatable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double
}

struct AnchorPoint: Equatable {
    let x: Double
    let y: Double
}

// Anchor horizontally centred under the traffic-light button (in Quartz global
// top-left coordinates), falling back to just below the raw click coordinates.
func anchorBelowButton(buttonFrame: QuartzRect?, fallbackClick: (x: Double, y: Double)) -> AnchorPoint {
    if let f = buttonFrame, f.width > 0, f.height > 0 {
        return AnchorPoint(x: f.x + f.width / 2.0, y: f.y + f.height)
    }
    return AnchorPoint(x: fallbackClick.x, y: fallbackClick.y + 10.0)
}

// Convert a Quartz top-left anchor to a Cocoa bottom-left panel origin and
// clamp inside the containing screen so the pill never clips off an edge.
func tooltipOriginInCocoa(
    anchor: AnchorPoint,
    panelSize: (width: Double, height: Double),
    primaryScreenHeight: Double,
    containingScreenCocoaFrame: CocoaRect?,
    gap: Double = 6.0,
    margin: Double = 8.0
) -> (x: Double, y: Double) {
    var x = anchor.x - panelSize.width / 2.0
    var y = primaryScreenHeight - (anchor.y + gap + panelSize.height)

    if let screen = containingScreenCocoaFrame {
        let minX = screen.x + margin
        let maxX = screen.x + screen.width - panelSize.width - margin
        if minX <= maxX {
            x = min(max(x, minX), maxX)
        }
        let minY = screen.y + margin
        let maxY = screen.y + screen.height - panelSize.height - margin
        if minY <= maxY {
            y = min(max(y, minY), maxY)
        }
    }
    return (round(x), round(y))
}

// ── button classification (pure, unit-tested) ────────────────────────────────

enum TrafficButtonKind: String, Equatable {
    case minimize = "AXMinimizeButton"
    case fullScreen = "AXFullScreenButton"
    case zoom = "AXZoomButton"

    var isGreen: Bool {
        self == .fullScreen || self == .zoom
    }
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

// ── green-button menu open detection (pure, unit-tested) ─────────────────────

struct OnScreenWindowSample: Equatable {
    let ownerName: String
    let ownerPid: pid_t
    let layer: Int
    let bounds: QuartzRect
}

enum GreenMenuState: Equatable {
    case closed
    case openForThisButton
    case openElsewhere
}

// macOS anchors the green-button dropdown right below (or above, near the
// bottom edge) the button, overlapping horizontally even at screen edges.
func isMenuRect(_ menu: QuartzRect, nearButton btn: QuartzRect) -> Bool {
    guard menu.width > 0, menu.height > 0, btn.width > 0, btn.height > 0 else {
        return false
    }
    let btnMidX = btn.x + btn.width / 2.0
    let horizNear = btnMidX >= (menu.x - 40.0) && btnMidX <= (menu.x + menu.width + 40.0)
    let belowGap = abs(menu.y - (btn.y + btn.height))
    let aboveGap = abs((menu.y + menu.height) - btn.y)
    return horizNear && (belowGap <= 40.0 || aboveGap <= 40.0)
}

func classifyGreenMenuState(
    windows: [OnScreenWindowSample],
    buttonFrame: QuartzRect?,
    ownerPid: pid_t
) -> GreenMenuState {
    var sawServiceElsewhere = false
    for w in windows where w.ownerName == zoomMenuServiceOwner && w.layer > 0 {
        if let btn = buttonFrame {
            if isMenuRect(w.bounds, nearButton: btn) {
                return .openForThisButton
            }
            sawServiceElsewhere = true
        } else {
            return .openForThisButton
        }
    }
    if let btn = buttonFrame {
        for w in windows where w.ownerPid == ownerPid && w.layer == popupMenuWindowLayer {
            if isMenuRect(w.bounds, nearButton: btn) {
                return .openForThisButton
            }
        }
    }
    return sawServiceElsewhere ? .openElsewhere : .closed
}

// ── event-tap state machine (pure, unit-tested) ──────────────────────────────

struct BlockedHit: Equatable {
    let kind: TrafficButtonKind
    let appName: String?
    let pid: pid_t
    let buttonFrame: QuartzRect?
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

enum TrafficEffect: Equatable {
    case none
    case showDeactivatedToast(anchor: AnchorPoint)
    case openGreenMenu(anchor: AnchorPoint)
    case dismissGreenMenu
}

struct TapResult: Equatable {
    let decision: TapDecision
    let effect: TrafficEffect
}

final class TrafficGuardEngine {
    let dryRun: Bool
    let quiet: Bool
    private let probeAt: (Double, Double) -> BlockedHit?
    private let greenMenuStateFor: (BlockedHit) -> GreenMenuState
    private let log: (String) -> Void

    private(set) var isSwallowingLeftClick = false
    private var pendingGreenDown: (x: Double, y: Double, hit: BlockedHit)?
    private(set) var blockedCount: UInt64 = 0
    private(set) var greenMenuCount: UInt64 = 0
    private(set) var greenDismissCount: UInt64 = 0
    private(set) var reenableCount: UInt64 = 0

    init(
        dryRun: Bool,
        quiet: Bool,
        probeAt: @escaping (Double, Double) -> BlockedHit?,
        greenMenuStateFor: @escaping (BlockedHit) -> GreenMenuState = { _ in .closed },
        log: @escaping (String) -> Void
    ) {
        self.dryRun = dryRun
        self.quiet = quiet
        self.probeAt = probeAt
        self.greenMenuStateFor = greenMenuStateFor
        self.log = log
    }

    func handle(_ event: TapEvent) -> TapResult {
        switch event {
        case .tapDisabledByTimeout:
            isSwallowingLeftClick = false
            pendingGreenDown = nil
            reenableCount += 1
            log("event tap disabled by timeout — re-enabling")
            return TapResult(decision: .reenableTap, effect: .none)

        case .tapDisabledByUserInput:
            isSwallowingLeftClick = false
            pendingGreenDown = nil
            reenableCount += 1
            log("event tap disabled by user input — re-enabling")
            return TapResult(decision: .reenableTap, effect: .none)

        case let .leftMouseDown(x, y):
            pendingGreenDown = nil
            if let hit = probeAt(x, y) {
                blockedCount += 1
                let owner = hit.appName ?? "pid \(hit.pid)"
                let menuState: GreenMenuState = hit.kind.isGreen ? greenMenuStateFor(hit) : .closed
                if dryRun {
                    isSwallowingLeftClick = false
                    let actionDesc: String
                    if !hit.kind.isGreen {
                        actionDesc = "block + show deactivated"
                    } else if menuState == .openForThisButton {
                        actionDesc = "dismiss green menu"
                    } else {
                        actionDesc = "open green menu"
                    }
                    log("DRY-RUN: would \(actionDesc) for \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                    return TapResult(decision: .passThrough, effect: .none)
                }
                isSwallowingLeftClick = true
                if hit.kind.isGreen {
                    switch menuState {
                    case .openForThisButton:
                        greenDismissCount += 1
                        if !quiet {
                            log("dismissed green menu for \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                        }
                        return TapResult(decision: .swallow, effect: .dismissGreenMenu)
                    case .openElsewhere:
                        pendingGreenDown = (x: x, y: y, hit: hit)
                        greenDismissCount += 1
                        if !quiet {
                            log("switched green menu to \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                        }
                        return TapResult(decision: .swallow, effect: .dismissGreenMenu)
                    case .closed:
                        pendingGreenDown = (x: x, y: y, hit: hit)
                        if !quiet {
                            log("intercepted \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y))) -> AXShowMenu")
                        }
                        return TapResult(decision: .swallow, effect: .none)
                    }
                } else {
                    if !quiet {
                        log("blocked \(hit.kind.rawValue) in \(owner) at (\(Int(x)),\(Int(y)))")
                    }
                    let anchor = anchorBelowButton(buttonFrame: hit.buttonFrame, fallbackClick: (x: x, y: y))
                    return TapResult(decision: .swallow, effect: .showDeactivatedToast(anchor: anchor))
                }
            }
            isSwallowingLeftClick = false
            return TapResult(decision: .passThrough, effect: .none)

        case .leftMouseDragged:
            return TapResult(decision: isSwallowingLeftClick ? .swallow : .passThrough, effect: .none)

        case let .leftMouseUp(x, y):
            if isSwallowingLeftClick {
                isSwallowingLeftClick = false
                if let pending = pendingGreenDown {
                    pendingGreenDown = nil
                    if hypot(x - pending.x, y - pending.y) <= greenClickReleaseTolerance {
                        greenMenuCount += 1
                        let anchor = anchorBelowButton(
                            buttonFrame: pending.hit.buttonFrame,
                            fallbackClick: (x: pending.x, y: pending.y)
                        )
                        return TapResult(decision: .swallow, effect: .openGreenMenu(anchor: anchor))
                    }
                }
                return TapResult(decision: .swallow, effect: .none)
            }
            pendingGreenDown = nil
            return TapResult(decision: .passThrough, effect: .none)

        case .other:
            return TapResult(decision: .passThrough, effect: .none)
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
    check("isGreen flag accurate", !TrafficButtonKind.minimize.isGreen && TrafficButtonKind.fullScreen.isGreen && TrafficButtonKind.zoom.isGreen)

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

    // 3. Anchor & Quartz-to-Cocoa tooltip positioning (single + multi-display + edge clamping)
    check("anchor uses button frame centre-bottom",
        anchorBelowButton(buttonFrame: QuartzRect(x: 34, y: 49, width: 16, height: 16), fallbackClick: (40, 55))
        == AnchorPoint(x: 42, y: 65))
    check("anchor falls back to click when no frame",
        anchorBelowButton(buttonFrame: nil, fallbackClick: (40, 55))
        == AnchorPoint(x: 40, y: 65))
    do {
        // Primary display 1800x1169; yellow dot near left edge (x=42) -> clamps x to 8
        let screen = CocoaRect(x: 0, y: 0, width: 1800, height: 1169)
        let origin = tooltipOriginInCocoa(
            anchor: AnchorPoint(x: 42, y: 65),
            panelSize: (width: 106, height: 26),
            primaryScreenHeight: 1169,
            containingScreenCocoaFrame: screen
        )
        check("left-edge clamp keeps pill on screen", origin.x == 8 && origin.y == 1072)
    }
    do {
        // External primary 2560x1440 + built-in display to the right at x=2560, Cocoa y=0..1169
        // Quartz y=320 on built-in -> Cocoa y = 1440 - (320 + 6 + 26) = 1088
        let rightScreen = CocoaRect(x: 2560, y: 0, width: 1800, height: 1169)
        let origin = tooltipOriginInCocoa(
            anchor: AnchorPoint(x: 2700, y: 320),
            panelSize: (width: 106, height: 26),
            primaryScreenHeight: 1440,
            containingScreenCocoaFrame: rightScreen
        )
        check("secondary right-display Quartz->Cocoa conversion", origin.x == 2647 && origin.y == 1088)
    }
    do {
        // Display to the left (negative x: -2560..0)
        let leftScreen = CocoaRect(x: -2560, y: 0, width: 2560, height: 1440)
        let origin = tooltipOriginInCocoa(
            anchor: AnchorPoint(x: -2520, y: 65),
            panelSize: (width: 106, height: 26),
            primaryScreenHeight: 1440,
            containingScreenCocoaFrame: leftScreen
        )
        check("negative left-display clamp keeps pill inside left screen", origin.x == -2552 && origin.y == 1343)
    }

    // 4. Engine: normal click passes through with zero drag/up probe calls
    do {
        var probeCalls = 0
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { _, _ in
            probeCalls += 1
            return nil
        }, log: { logs.append($0) })

        check("normal mouseDown passes", eng.handle(.leftMouseDown(x: 500, y: 400)) == TapResult(decision: .passThrough, effect: .none))
        check("normal mouseDragged passes", eng.handle(.leftMouseDragged(x: 520, y: 410)) == TapResult(decision: .passThrough, effect: .none))
        check("normal mouseUp passes", eng.handle(.leftMouseUp(x: 520, y: 410)) == TapResult(decision: .passThrough, effect: .none))
        check("probe called only on mouseDown", probeCalls == 1)
        check("normal click logs nothing", logs.isEmpty)
        check("blockedCount stays 0", eng.blockedCount == 0)
    }

    // 5. Engine: yellow button swallows down/drag/up and triggers "deactivated" toast on down
    do {
        var probeCalls = 0
        var logs: [String] = []
        let yellowFrame = QuartzRect(x: 41, y: 56, width: 16, height: 16)
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { x, _ in
            probeCalls += 1
            return x < 100 ? BlockedHit(kind: .minimize, appName: "Finder", pid: 42, buttonFrame: yellowFrame) : nil
        }, log: { logs.append($0) })

        let down = eng.handle(.leftMouseDown(x: 49, y: 64))
        check("yellow mouseDown swallowed + shows toast", down == TapResult(decision: .swallow, effect: .showDeactivatedToast(anchor: AnchorPoint(x: 49, y: 72))))
        check("isSwallowingLeftClick set", eng.isSwallowingLeftClick)
        check("yellow drag swallowed without effect", eng.handle(.leftMouseDragged(x: 50, y: 65)) == TapResult(decision: .swallow, effect: .none))
        check("yellow up swallowed without effect", eng.handle(.leftMouseUp(x: 50, y: 65)) == TapResult(decision: .swallow, effect: .none))
        check("isSwallowingLeftClick cleared on up", !eng.isSwallowingLeftClick)
        check("probe not called on drag/up", probeCalls == 1)
        check("subsequent normal click passes", eng.handle(.leftMouseDown(x: 400, y: 400)) == TapResult(decision: .passThrough, effect: .none))
        check("yellow click logged with app name", logs.count == 1 && logs[0].contains("AXMinimizeButton") && logs[0].contains("Finder"))
        check("blockedCount incremented", eng.blockedCount == 1 && eng.greenMenuCount == 0)
    }

    // 6. Engine: green button swallows down/drag/up and opens dropdown menu on release
    do {
        var logs: [String] = []
        let greenFrame = QuartzRect(x: 57, y: 49, width: 16, height: 16)
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { _, _ in
            BlockedHit(kind: .fullScreen, appName: "Antigravity", pid: 99, buttonFrame: greenFrame)
        }, log: { logs.append($0) })

        check("green mouseDown swallows without opening yet", eng.handle(.leftMouseDown(x: 65, y: 57)) == TapResult(decision: .swallow, effect: .none))
        check("green small jitter drag swallowed", eng.handle(.leftMouseDragged(x: 67, y: 58)) == TapResult(decision: .swallow, effect: .none))
        let up = eng.handle(.leftMouseUp(x: 67, y: 58))
        check("green mouseUp opens menu", up == TapResult(decision: .swallow, effect: .openGreenMenu(anchor: AnchorPoint(x: 65, y: 65))))
        check("greenMenuCount incremented", eng.greenMenuCount == 1)

        // Dragging far away before releasing cancels opening the menu
        _ = eng.handle(.leftMouseDown(x: 65, y: 57))
        let farUp = eng.handle(.leftMouseUp(x: 200, y: 200))
        check("green drag-away cancels menu open", farUp == TapResult(decision: .swallow, effect: .none))
        check("greenMenuCount unchanged on drag-away", eng.greenMenuCount == 1)
    }

    // 6b. Green-menu window detection & click-to-toggle (open -> dismiss -> open, plus cross-window switch)
    do {
        let finderBtn = QuartzRect(x: 444, y: 173, width: 16, height: 16)
        let finderMenu = QuartzRect(x: 412, y: 188, width: 310, height: 253)
        let otherBtn = QuartzRect(x: 1200, y: 56, width: 16, height: 16)
        let aboveBtn = QuartzRect(x: 444, y: 1000, width: 16, height: 16)
        let aboveMenu = QuartzRect(x: 412, y: 747, width: 310, height: 253)
        let serviceWin = OnScreenWindowSample(ownerName: zoomMenuServiceOwner, ownerPid: 3262, layer: 101, bounds: finderMenu)
        let inProcessWin = OnScreenWindowSample(ownerName: "CustomApp", ownerPid: 555, layer: 101, bounds: finderMenu)
        let unrelatedWin = OnScreenWindowSample(ownerName: "Finder", ownerPid: 1267, layer: 0, bounds: QuartzRect(x: 0, y: 38, width: 900, height: 1131))

        check("no popup -> closed", classifyGreenMenuState(windows: [unrelatedWin], buttonFrame: finderBtn, ownerPid: 1267) == .closed)
        check("ThemeWidgetControlViewService below button -> openForThisButton", classifyGreenMenuState(windows: [unrelatedWin, serviceWin], buttonFrame: finderBtn, ownerPid: 1267) == .openForThisButton)
        check("ThemeWidgetControlViewService far from other window -> openElsewhere", classifyGreenMenuState(windows: [serviceWin], buttonFrame: otherBtn, ownerPid: 888) == .openElsewhere)
        check("ThemeWidgetControlViewService without frame -> openForThisButton", classifyGreenMenuState(windows: [serviceWin], buttonFrame: nil, ownerPid: 1267) == .openForThisButton)
        check("menu flipped above button near bottom edge -> openForThisButton", isMenuRect(aboveMenu, nearButton: aboveBtn))
        check("in-process layer-101 popup for same pid -> openForThisButton", classifyGreenMenuState(windows: [inProcessWin], buttonFrame: finderBtn, ownerPid: 555) == .openForThisButton)
        check("in-process layer-101 popup for different pid ignored", classifyGreenMenuState(windows: [inProcessWin], buttonFrame: finderBtn, ownerPid: 999) == .closed)

        var liveState: GreenMenuState = .closed
        var logs: [String] = []
        let eng = TrafficGuardEngine(
            dryRun: false,
            quiet: false,
            probeAt: { _, _ in BlockedHit(kind: .fullScreen, appName: "Finder", pid: 1267, buttonFrame: finderBtn) },
            greenMenuStateFor: { _ in liveState },
            log: { logs.append($0) }
        )

        // 1st click while closed -> opens on up
        check("toggle 1st click down swallows", eng.handle(.leftMouseDown(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .none))
        check("toggle 1st click up opens menu", eng.handle(.leftMouseUp(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .openGreenMenu(anchor: AnchorPoint(x: 452, y: 189))))

        // 2nd click while open -> dismisses immediately on down, up does NOT reopen
        liveState = .openForThisButton
        check("toggle 2nd click down dismisses", eng.handle(.leftMouseDown(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .dismissGreenMenu))
        check("toggle 2nd click up stays closed", eng.handle(.leftMouseUp(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .none))
        check("dismiss count incremented, open count unchanged", eng.greenDismissCount == 1 && eng.greenMenuCount == 1)

        // Clicking a different window's green button while another menu is open -> dismisses on down, opens new on up
        liveState = .openElsewhere
        check("cross-window click down dismisses old", eng.handle(.leftMouseDown(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .dismissGreenMenu))
        check("cross-window click up opens new", eng.handle(.leftMouseUp(x: 452, y: 181)) == TapResult(decision: .swallow, effect: .openGreenMenu(anchor: AnchorPoint(x: 452, y: 189))))
        check("cross-window counts updated", eng.greenDismissCount == 2 && eng.greenMenuCount == 2)
    }

    // 7. Engine: tap disable clears swallow + pending green state and requests re-enable
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: false, probeAt: { _, _ in
            BlockedHit(kind: .fullScreen, appName: "Antigravity", pid: 99, buttonFrame: nil)
        }, log: { logs.append($0) })

        check("start swallow", eng.handle(.leftMouseDown(x: 57, y: 49)).decision == .swallow)
        check("timeout requests reenable", eng.handle(.tapDisabledByTimeout) == TapResult(decision: .reenableTap, effect: .none))
        check("swallow state reset on timeout", !eng.isSwallowingLeftClick)
        check("stray mouseUp after timeout passes without opening menu", eng.handle(.leftMouseUp(x: 57, y: 49)) == TapResult(decision: .passThrough, effect: .none))
        check("user-input disable requests reenable", eng.handle(.tapDisabledByUserInput) == TapResult(decision: .reenableTap, effect: .none))
        check("reenableCount tracked", eng.reenableCount == 2 && eng.greenMenuCount == 0)
    }

    // 8. Engine: dry-run logs without swallowing or triggering side effects
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: true, quiet: true, probeAt: { _, _ in
            BlockedHit(kind: .zoom, appName: "System Settings", pid: 77, buttonFrame: nil)
        }, log: { logs.append($0) })

        check("dry-run passes mouseDown without effect", eng.handle(.leftMouseDown(x: 64, y: 56)) == TapResult(decision: .passThrough, effect: .none))
        check("dry-run does not arm swallow", !eng.isSwallowingLeftClick)
        check("dry-run passes mouseUp without effect", eng.handle(.leftMouseUp(x: 64, y: 56)) == TapResult(decision: .passThrough, effect: .none))
        check("dry-run logs even with --quiet", logs.count == 1 && logs[0].contains("DRY-RUN") && logs[0].contains("AXZoomButton"))
    }

    // 9. Engine: quiet suppresses normal blocked-click log lines
    do {
        var logs: [String] = []
        let eng = TrafficGuardEngine(dryRun: false, quiet: true, probeAt: { _, _ in
            BlockedHit(kind: .minimize, appName: nil, pid: 12, buttonFrame: nil)
        }, log: { logs.append($0) })

        check("quiet still swallows + toasts", eng.handle(.leftMouseDown(x: 41, y: 56)).decision == .swallow)
        check("quiet suppresses click log", logs.isEmpty)
        check("back-to-back mouseDown without mouseUp re-evaluates", eng.handle(.leftMouseDown(x: 41, y: 56)).decision == .swallow && eng.blockedCount == 2)
    }

    // 10. CLI parsing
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

// ── subtle non-activating "deactivated" toast pill ───────────────────────────

final class DeactivatedToastController {
    private var panel: NSPanel?
    private var panelSize: CGSize = .zero
    private var generation: UInt64 = 0
    private var hideWorkItem: DispatchWorkItem?

    private func ensurePanel() -> NSPanel {
        if let existing = panel {
            return existing
        }

        let text = "deactivated"
        let font = NSFont.systemFont(ofSize: 12, weight: .medium)
        let textSize = (text as NSString).size(withAttributes: [.font: font])
        let padX: CGFloat = 11
        let width = ceil(padX * 2 + textSize.width + 2)
        let height: CGFloat = 26
        panelSize = CGSize(width: width, height: height)

        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue + 1)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let bg = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
        bg.material = .hudWindow
        bg.blendingMode = .behindWindow
        bg.state = .active
        bg.appearance = NSAppearance(named: .darkAqua)
        bg.wantsLayer = true
        bg.layer?.cornerRadius = height / 2
        bg.layer?.masksToBounds = true
        bg.layer?.borderWidth = 1
        bg.layer?.borderColor = NSColor(white: 1.0, alpha: 0.22).cgColor

        let label = NSTextField(labelWithString: text)
        label.font = font
        label.textColor = NSColor(white: 1.0, alpha: 0.92)
        label.alignment = .center
        let labelY = round((height - textSize.height) / 2)
        label.frame = NSRect(
            x: 0,
            y: labelY,
            width: width,
            height: ceil(textSize.height)
        )
        bg.addSubview(label)

        p.contentView = bg
        p.alphaValue = 0
        panel = p
        return p
    }

    func show(at anchor: AnchorPoint) {
        let p = ensurePanel()
        hideWorkItem?.cancel()
        generation &+= 1
        let currentGen = generation

        let screens = NSScreen.screens
        let primaryHeight = Double(screens.first?.frame.height ?? 0)
        let cocoaAnchorPoint = NSPoint(x: anchor.x, y: primaryHeight - anchor.y)
        let containingScreen = screens.first { $0.frame.contains(cocoaAnchorPoint) } ?? screens.first
        let screenRect = containingScreen.map {
            CocoaRect(
                x: Double($0.frame.origin.x),
                y: Double($0.frame.origin.y),
                width: Double($0.frame.size.width),
                height: Double($0.frame.size.height)
            )
        }

        let origin = tooltipOriginInCocoa(
            anchor: anchor,
            panelSize: (width: Double(panelSize.width), height: Double(panelSize.height)),
            primaryScreenHeight: primaryHeight,
            containingScreenCocoaFrame: screenRect
        )
        p.setFrameOrigin(NSPoint(x: origin.x, y: origin.y))
        p.orderFrontRegardless()

        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.08
            p.animator().alphaValue = 1.0
        }

        let work = DispatchWorkItem { [weak self] in
            guard let self = self, self.generation == currentGen, let p = self.panel else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.22
                p.animator().alphaValue = 0.0
            }, completionHandler: { [weak self] in
                guard let self = self, self.generation == currentGen else { return }
                self.panel?.orderOut(nil)
            })
        }
        hideWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85, execute: work)
    }

    func hideImmediately() {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        generation &+= 1
        panel?.orderOut(nil)
    }
}

// ── live Accessibility probe ─────────────────────────────────────────────────

struct LiveProbeResult {
    let hit: BlockedHit
    let element: AXUIElement
}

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

    private func copyButtonFrame(_ element: AXUIElement) -> QuartzRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(element, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let pRef = posRef, let sRef = sizeRef,
              CFGetTypeID(pRef) == AXValueGetTypeID(),
              CFGetTypeID(sRef) == AXValueGetTypeID() else {
            return nil
        }
        var pos = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(unsafeBitCast(pRef, to: AXValue.self), .cgPoint, &pos),
              AXValueGetValue(unsafeBitCast(sRef, to: AXValue.self), .cgSize, &size) else {
            return nil
        }
        return QuartzRect(x: Double(pos.x), y: Double(pos.y), width: Double(size.width), height: Double(size.height))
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

    private func hitResult(element: AXUIElement, kind: TrafficButtonKind) -> LiveProbeResult {
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        let appName = pid > 0 ? NSRunningApplication(processIdentifier: pid)?.localizedName : nil
        let frame = copyButtonFrame(element)
        return LiveProbeResult(
            hit: BlockedHit(kind: kind, appName: appName, pid: pid, buttonFrame: frame),
            element: element
        )
    }

    func probe(x: Double, y: Double) -> LiveProbeResult? {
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
                return hitResult(element: el, kind: kind)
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
                return hitResult(element: parent, kind: kind)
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
    private let probe: LiveAccessibilityProbe
    private let toast = DeactivatedToastController()
    private let quiet: Bool
    private var pendingGreenElement: AXUIElement?
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var retryTimer: Timer?
    private var loggedUntrusted = false

    private(set) var engine: TrafficGuardEngine!

    init(config: RunConfig) {
        self.probe = LiveAccessibilityProbe(timeoutMs: config.timeoutMs)
        self.quiet = config.quiet
        self.engine = TrafficGuardEngine(
            dryRun: config.dryRun,
            quiet: config.quiet,
            probeAt: { [weak self] x, y in
                guard let self = self else { return nil }
                self.pendingGreenElement = nil
                guard let res = self.probe.probe(x: x, y: y) else { return nil }
                if res.hit.kind.isGreen {
                    self.pendingGreenElement = res.element
                }
                return res.hit
            },
            greenMenuStateFor: { [weak self] hit in
                guard let self = self else { return .closed }
                return classifyGreenMenuState(
                    windows: self.currentOnScreenWindows(),
                    buttonFrame: hit.buttonFrame,
                    ownerPid: hit.pid
                )
            },
            log: logLine
        )
        // Warm up the WindowServer window-list connection once at startup so
        // the very first green-button click checks menu state in ~0.2 ms.
        _ = currentOnScreenWindows()
    }

    private func currentOnScreenWindows() -> [OnScreenWindowSample] {
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        var out: [OnScreenWindowSample] = []
        out.reserveCapacity(list.count)
        for w in list {
            let layer = w[kCGWindowLayer as String] as? Int ?? 0
            guard layer > 0 else { continue }
            let owner = w[kCGWindowOwnerName as String] as? String ?? ""
            let pid = pid_t(w[kCGWindowOwnerPID as String] as? Int ?? 0)
            let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
            let rect = QuartzRect(
                x: (b["X"] as? NSNumber)?.doubleValue ?? 0,
                y: (b["Y"] as? NSNumber)?.doubleValue ?? 0,
                width: (b["Width"] as? NSNumber)?.doubleValue ?? 0,
                height: (b["Height"] as? NSNumber)?.doubleValue ?? 0
            )
            out.append(OnScreenWindowSample(ownerName: owner, ownerPid: pid, layer: layer, bounds: rect))
        }
        return out
    }

    private func dismissGreenMenu() {
        DispatchQueue.global(qos: .userInteractive).async {
            let src = CGEventSource(stateID: .privateState)
            src?.localEventsSuppressionInterval = 0.0
            if let down = CGEvent(keyboardEventSource: src, virtualKey: escapeKeyCode, keyDown: true),
               let up = CGEvent(keyboardEventSource: src, virtualKey: escapeKeyCode, keyDown: false) {
                down.flags = []
                up.flags = []
                down.post(tap: .cghidEventTap)
                up.post(tap: .cghidEventTap)
            }
        }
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
        pendingGreenElement = nil
        toast.hideImmediately()
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let src = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), src, .commonModes)
            runLoopSource = nil
        }
        eventTap = nil
    }

    private func triggerGreenMenu(element: AXUIElement, fallbackAnchor: AnchorPoint) {
        let quiet = self.quiet
        DispatchQueue.global(qos: .userInteractive).async { [weak self] in
            AXUIElementSetMessagingTimeout(element, 0.5)
            var actionsRef: CFArray?
            let actionsErr = AXUIElementCopyActionNames(element, &actionsRef)
            let actions = (actionsRef as? [String]) ?? []
            guard actionsErr == .success, actions.contains(kAXShowMenuAction as String) else {
                if !quiet {
                    logLine("green button lacks AXShowMenu (err=\(actionsErr.rawValue)) — showing deactivated pill")
                }
                DispatchQueue.main.async {
                    self?.toast.show(at: fallbackAnchor)
                }
                return
            }

            let err = AXUIElementPerformAction(element, kAXShowMenuAction as CFString)
            switch err {
            case .success:
                break
            case .cannotComplete:
                // Some apps keep the AX reply open while the menu is displayed;
                // our 0.5 s client timeout does not close the menu.
                break
            default:
                if !quiet {
                    logLine("AXShowMenu failed (err=\(err.rawValue)) — showing deactivated pill")
                }
                DispatchQueue.main.async {
                    self?.toast.show(at: fallbackAnchor)
                }
            }
        }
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
        logLine("event tap active — yellow: blocked + deactivated pill, green: click-to-toggle dropdown menu")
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

        let result = engine.handle(tapEvent)
        switch result.effect {
        case .none:
            if case .leftMouseUp = tapEvent {
                pendingGreenElement = nil
            } else if result.decision == .reenableTap {
                pendingGreenElement = nil
            }
        case let .showDeactivatedToast(anchor):
            pendingGreenElement = nil
            toast.show(at: anchor)
        case let .openGreenMenu(anchor):
            if let el = pendingGreenElement {
                pendingGreenElement = nil
                triggerGreenMenu(element: el, fallbackAnchor: anchor)
            }
        case .dismissGreenMenu:
            dismissGreenMenu()
        }

        switch result.decision {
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

    let runtime = TrafficGuardRuntime(config: config)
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
            logLine("stopping (signal \(sig), blocked=\(runtime.engine.blockedCount), greenMenus=\(runtime.engine.greenMenuCount), greenDismissed=\(runtime.engine.greenDismissCount))")
            runtime.stop()
            exit(0)
        }
        src.resume()
        return src
    }
    _ = sigSources

    app.run()
}

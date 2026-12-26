// ─────────────────────────────────────────────────────────────────────────────
// display_watcher — run a command (custom_wake) reliably whenever the RME
//                   Babyface Pro USB interface (default: --watch usb) or an
//                   external display (--watch displays) is added or removed.
//
// Why a standalone IOKit/CoreGraphics/AppKit helper instead of yabai / sketchybar:
//   • independent of yabai, sketchybar, and coreaudiod (custom_wake restarts
//     yabai/sketchybar and may recover coreaudiod without triggering itself)
//   • default --watch usb watches RME USB attach/detach via IOKit
//     (idVendor=10809, product matching "Babyface") — ignores foreign monitors,
//     TVs, projectors, AirPlay, Sidecar, clamshell, and BetterDisplay tweaks,
//     and also works when the Babyface is plugged in solo without a monitor
//   • optional --on-display-change <cmd> (in --watch usb mode) runs a
//     lightweight secondary engine on CoreGraphics display topology changes
//     (e.g. `sketchybar --reload` when the external monitor switches to an
//     Xbox while the Babyface stays attached), suppressing itself whenever a
//     Babyface USB change is already running or pending (so custom_wake isn't
//     duplicated)
//   • compares the settled device/display set instead of reacting to every raw
//     callback; freezes the remembered set during sleep, screen-sleep, DarkWake,
//     and the Lock Screen — so waking at the desk never false-triggers, while
//     (un)plugging while asleep fires cleanly right after unlock
//   • if hardware changes again while the command is already running, schedules
//     one clean follow-up run instead of letting custom_wake's lock drop it
//
// Built by:   install.sh (swiftc -O, signed com.q.display_watcher)
// Started by: launchagents/com.q.display_watcher.plist (KeepAlive)
// ─────────────────────────────────────────────────────────────────────────────
import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import IOKit
import IOKit.usb
import QuartzCore

// ── USB device inspection (IOKit) ───────────────────────────────────────────

let defaultRmeVendorId: Int = 10809   // 0x2a39 — RME (Babyface Pro)

struct UsbDeviceInfo {
    let vendorId: Int
    let productName: String
    let serial: String

    var identifier: String {
        serial.isEmpty ? productName : serial
    }
}

private func usbStringProperty(_ service: io_service_t, keys: [String]) -> String {
    for key in keys {
        if let prop = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String,
           !prop.isEmpty {
            return prop
        }
    }
    return ""
}

private func usbIntProperty(_ service: io_service_t, key: String) -> Int? {
    guard let prop = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else {
        return nil
    }
    if let n = prop as? Int { return n }
    if let n = prop as? NSNumber { return n.intValue }
    return nil
}

func usbMatchingDict(vendorId: Int?) -> NSMutableDictionary? {
    guard let dict = IOServiceMatching("IOUSBHostDevice") as NSMutableDictionary? else {
        return nil
    }
    if let vid = vendorId {
        dict[kIOPropertyMatchKey] = [kUSBVendorID: NSNumber(value: vid)]
    }
    return dict
}

func currentUsbTargets(vendorId: Int, nameContains: String) -> [UsbDeviceInfo] {
    guard let matching = usbMatchingDict(vendorId: vendorId) else { return [] }
    var iter: io_iterator_t = 0
    guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) == KERN_SUCCESS else {
        return []
    }
    defer { IOObjectRelease(iter) }

    var results: [UsbDeviceInfo] = []
    let needle = nameContains.lowercased()
    var service = IOIteratorNext(iter)
    while service != 0 {
        defer {
            IOObjectRelease(service)
            service = IOIteratorNext(iter)
        }
        let name = usbStringProperty(service, keys: ["USB Product Name", "kUSBProductString"])
        if !needle.isEmpty && !name.lowercased().contains(needle) {
            continue
        }
        let vid = usbIntProperty(service, key: kUSBVendorID) ?? vendorId
        let serial = usbStringProperty(service, keys: ["USB Serial Number", "kUSBSerialNumberString"])
        results.append(UsbDeviceInfo(vendorId: vid, productName: name, serial: serial))
    }
    return results
}

func currentUsbIds(vendorId: Int, nameContains: String) -> Set<String> {
    Set(currentUsbTargets(vendorId: vendorId, nameContains: nameContains).map { $0.identifier })
}

// ── display inspection ──────────────────────────────────────────────────────

struct DisplayInfo {
    let id: CGDirectDisplayID
    let uuid: String
    let isBuiltin: Bool
    let isAsleep: Bool
    let isInMirrorSet: Bool
    let width: Int
    let height: Int
    let vendor: UInt32
    let model: UInt32
    let serial: UInt32
}

func currentDisplays() -> [DisplayInfo] {
    var count: UInt32 = 0
    guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else {
        return []
    }
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    guard CGGetOnlineDisplayList(count, &ids, &count) == .success else {
        return []
    }
    return ids.prefix(Int(count)).map { id in
        let vendor = CGDisplayVendorNumber(id)
        let model = CGDisplayModelNumber(id)
        let serial = CGDisplaySerialNumber(id)
        let uuid: String
        if let cfUUID = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(),
           let cfStr = CFUUIDCreateString(nil, cfUUID) {
            uuid = cfStr as String
        } else {
            uuid = String(format: "v%04x-m%04x-s%08x", vendor, model, serial)
        }
        return DisplayInfo(
            id: id,
            uuid: uuid,
            isBuiltin: CGDisplayIsBuiltin(id) != 0,
            isAsleep: CGDisplayIsAsleep(id) != 0,
            isInMirrorSet: CGDisplayIsInMirrorSet(id) != 0,
            width: CGDisplayPixelsWide(id),
            height: CGDisplayPixelsHigh(id),
            vendor: vendor,
            model: model,
            serial: serial
        )
    }
}

func currentExternalUUIDs() -> Set<String> {
    Set(currentDisplays().filter { !$0.isBuiltin }.map { $0.uuid })
}

func currentAllDisplayUUIDs() -> Set<String> {
    Set(currentDisplays().map { $0.uuid })
}

func allDisplaysAsleep() -> Bool {
    let displays = currentDisplays()
    return displays.isEmpty || displays.allSatisfy { $0.isAsleep }
}

func querySessionLockedOrOffConsole() -> Bool {
    guard let dict = CGSessionCopyCurrentDictionary() as? [String: Any] else {
        return false
    }
    if let onConsole = dict["kCGSSessionOnConsoleKey"] as? Bool, !onConsole {
        return true
    }
    if let onConsoleNum = dict["kCGSSessionOnConsoleKey"] as? Int, onConsoleNum == 0 {
        return true
    }
    if let locked = dict["CGSSessionScreenIsLocked"] as? Bool, locked {
        return true
    }
    if let lockedNum = dict["CGSSessionScreenIsLocked"] as? Int, lockedNum != 0 {
        return true
    }
    return false
}

func formatUUIDSet(_ set: Set<String>) -> String {
    set.isEmpty ? "none" : set.sorted().joined(separator: ",")
}

func describeFlags(_ flags: CGDisplayChangeSummaryFlags) -> String {
    let map: [(CGDisplayChangeSummaryFlags, String)] = [
        (.beginConfigurationFlag, "begin"),
        (.movedFlag, "moved"),
        (.setMainFlag, "setMain"),
        (.setModeFlag, "setMode"),
        (.addFlag, "add"),
        (.removeFlag, "remove"),
        (.enabledFlag, "enabled"),
        (.disabledFlag, "disabled"),
        (.mirrorFlag, "mirror"),
        (.unMirrorFlag, "unMirror"),
        (.desktopShapeChangedFlag, "desktopShape"),
    ]
    let names = map.compactMap { flags.contains($0.0) ? $0.1 : nil }
    return names.isEmpty ? "raw(\(flags.rawValue))" : names.joined(separator: "|")
}

// ── logging ─────────────────────────────────────────────────────────────────

let logDateFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
    return f
}()

func logLine(_ msg: String) {
    print("[\(logDateFormatter.string(from: Date()))] \(msg)")
}

// ── state machine (OS-independent so --self-test can verify every edge case) ─

final class DisplayWatcherEngine {
    let settleDelay: TimeInterval
    let wakeSettleDelay: TimeInterval
    let dryRun: Bool
    let commandDescription: String
    let targetLabel: String

    private let queryExternal: () -> Set<String>
    private let querySessionBlocked: () -> Bool
    private let shouldSuppress: () -> Bool
    private let scheduleTimer: (TimeInterval, @escaping () -> Void) -> () -> Void
    private let runCommand: (@escaping (Int32) -> Void) -> Void
    private let log: (String) -> Void

    private(set) var lastSettledExternal: Set<String>
    private(set) var isSleeping = false
    private(set) var isScreenAsleep = false
    private(set) var isLocked: Bool
    private(set) var isRunning = false
    private var lastRunExternal: Set<String>?
    private var pendingRecheck = false
    private var inWakeWindow = false
    private var cancelTimer: (() -> Void)?

    init(
        settleDelay: TimeInterval,
        wakeSettleDelay: TimeInterval,
        dryRun: Bool,
        commandDescription: String,
        targetLabel: String = "external displays",
        initialLocked: Bool,
        queryExternal: @escaping () -> Set<String>,
        querySessionBlocked: @escaping () -> Bool,
        shouldSuppress: @escaping () -> Bool = { false },
        scheduleTimer: @escaping (TimeInterval, @escaping () -> Void) -> () -> Void,
        runCommand: @escaping (@escaping (Int32) -> Void) -> Void,
        log: @escaping (String) -> Void
    ) {
        self.settleDelay = settleDelay
        self.wakeSettleDelay = wakeSettleDelay
        self.dryRun = dryRun
        self.commandDescription = commandDescription
        self.targetLabel = targetLabel
        self.isLocked = initialLocked
        self.queryExternal = queryExternal
        self.querySessionBlocked = querySessionBlocked
        self.shouldSuppress = shouldSuppress
        self.scheduleTimer = scheduleTimer
        self.runCommand = runCommand
        self.log = log
        self.lastSettledExternal = queryExternal()
    }

    private func isBlocked() -> Bool {
        isSleeping || isScreenAsleep || isLocked || querySessionBlocked()
    }

    private func clearTimer() {
        cancelTimer?()
        cancelTimer = nil
    }

    private func armTimer(delay: TimeInterval, reason: String) {
        clearTimer()
        log("armed settle timer (\(String(format: "%.1f", delay))s) — \(reason)")
        cancelTimer = scheduleTimer(delay) { [weak self] in
            guard let self = self else { return }
            self.cancelTimer = nil
            self.evaluateSettled()
        }
    }

    func onDisplayReconfig(detail: String) {
        let now = queryExternal()
        if isSleeping || isScreenAsleep || isLocked {
            pendingRecheck = true
            clearTimer()
            log("event (\(detail)) while inactive [sleep=\(isSleeping) screenSleep=\(isScreenAsleep) locked=\(isLocked)] — frozen \(targetLabel) at [\(formatUUIDSet(lastSettledExternal))], now [\(formatUUIDSet(now))]")
            return
        }
        log("event (\(detail)) — \(targetLabel) now [\(formatUUIDSet(now))]")
        let delay = inWakeWindow ? wakeSettleDelay : settleDelay
        armTimer(delay: delay, reason: detail)
    }

    func onWillSleep() {
        isSleeping = true
        inWakeWindow = false
        clearTimer()
        log("system will sleep — freezing \(targetLabel) at [\(formatUUIDSet(lastSettledExternal))]")
    }

    func onDidWake() {
        isSleeping = false
        pendingRecheck = true
        if isBlocked() {
            log("system did wake — still blocked (screenSleep=\(isScreenAsleep) locked=\(isLocked) sessionBlocked=\(querySessionBlocked())), waiting")
            return
        }
        inWakeWindow = true
        armTimer(delay: wakeSettleDelay, reason: "system did wake")
    }

    func onScreensDidSleep() {
        isScreenAsleep = true
        inWakeWindow = false
        clearTimer()
        log("screens did sleep — freezing \(targetLabel) at [\(formatUUIDSet(lastSettledExternal))]")
    }

    func onScreensDidWake() {
        isScreenAsleep = false
        pendingRecheck = true
        if isBlocked() {
            log("screens did wake — still blocked (sleep=\(isSleeping) locked=\(isLocked) sessionBlocked=\(querySessionBlocked())), waiting")
            return
        }
        inWakeWindow = true
        armTimer(delay: wakeSettleDelay, reason: "screens did wake")
    }

    func onScreenLocked() {
        isLocked = true
        inWakeWindow = false
        clearTimer()
        log("screen locked — freezing \(targetLabel) at [\(formatUUIDSet(lastSettledExternal))]")
    }

    func onScreenUnlocked() {
        isLocked = false
        let now = queryExternal()
        let needsCheck = pendingRecheck || now != lastSettledExternal
        if !needsCheck {
            log("screen unlocked — no \(targetLabel) changes pending")
            return
        }
        if isBlocked() {
            log("screen unlocked — still blocked (sleep=\(isSleeping) screenSleep=\(isScreenAsleep) sessionBlocked=\(querySessionBlocked())), waiting")
            return
        }
        inWakeWindow = true
        armTimer(delay: wakeSettleDelay, reason: "screen unlocked")
    }

    func evaluateSettled() {
        if isBlocked() {
            pendingRecheck = true
            log("settle fired while blocked — deferring recheck")
            return
        }
        pendingRecheck = false
        inWakeWindow = false

        if isRunning {
            log("settle fired while command is already running — will recheck on exit")
            return
        }

        let current = queryExternal()
        if current == lastSettledExternal {
            log("settled: \(targetLabel) unchanged [\(formatUUIDSet(current))] — no action")
            return
        }

        let previous = lastSettledExternal
        lastSettledExternal = current

        if shouldSuppress() {
            log("settled: \(targetLabel) changed [\(formatUUIDSet(previous))] -> [\(formatUUIDSet(current))] — suppressed (primary watcher active/pending)")
            return
        }

        log("settled: \(targetLabel) changed [\(formatUUIDSet(previous))] -> [\(formatUUIDSet(current))]")

        if dryRun {
            log("DRY-RUN: would run \(commandDescription)")
            return
        }

        isRunning = true
        lastRunExternal = current
        log("running \(commandDescription)")
        runCommand { [weak self] exitCode in
            guard let self = self else { return }
            self.onCommandFinished(exitCode: exitCode)
        }
    }

    private func onCommandFinished(exitCode: Int32) {
        isRunning = false
        let runTarget = lastRunExternal
        lastRunExternal = nil
        let after = queryExternal()
        log("finished (exit \(exitCode)) — \(targetLabel) now [\(formatUUIDSet(after))]")

        if let runTarget = runTarget, after != runTarget {
            if isBlocked() {
                pendingRecheck = true
                log("\(targetLabel) changed during run [\(formatUUIDSet(runTarget))] -> [\(formatUUIDSet(after))], deferred while blocked")
            } else {
                armTimer(delay: settleDelay, reason: "\(targetLabel) changed during run")
            }
        }
    }
}

// ── self-test suite (--self-test) ───────────────────────────────────────────

func runSelfTests() -> Int32 {
    var failures = 0
    func assertEq<T: Equatable>(_ actual: T, _ expected: T, _ label: String) {
        if actual != expected {
            fputs("FAIL  \(label): expected \(expected), got \(actual)\n", stderr)
            failures += 1
        }
    }

    final class Harness {
        final class State {
            var external: Set<String>
            var sessionBlocked = false
            var suppressed = false
            var runs: [Set<String>] = []
            var activeCompletion: ((Int32) -> Void)?
            var pendingTimer: (id: UUID, delay: TimeInterval, fire: () -> Void)?

            init(external: Set<String>) {
                self.external = external
            }
        }

        let state: State
        let engine: DisplayWatcherEngine

        var external: Set<String> {
            get { state.external }
            set { state.external = newValue }
        }
        var sessionBlocked: Bool {
            get { state.sessionBlocked }
            set { state.sessionBlocked = newValue }
        }
        var suppressed: Bool {
            get { state.suppressed }
            set { state.suppressed = newValue }
        }
        var runs: [Set<String>] { state.runs }
        var pendingTimer: (delay: TimeInterval, fire: () -> Void)? {
            state.pendingTimer.map { ($0.delay, $0.fire) }
        }

        init(initialExternal: Set<String>, dryRun: Bool = false) {
            let s = State(external: initialExternal)
            self.state = s
            self.engine = DisplayWatcherEngine(
                settleDelay: 3.5,
                wakeSettleDelay: 5.0,
                dryRun: dryRun,
                commandDescription: "custom_wake",
                initialLocked: false,
                queryExternal: { s.external },
                querySessionBlocked: { s.sessionBlocked },
                shouldSuppress: { s.suppressed },
                scheduleTimer: { delay, cb in
                    let id = UUID()
                    s.pendingTimer = (id, delay, cb)
                    return {
                        if s.pendingTimer?.id == id {
                            s.pendingTimer = nil
                        }
                    }
                },
                runCommand: { done in
                    s.runs.append(s.external)
                    s.activeCompletion = done
                },
                log: { _ in }
            )
        }

        func fireTimer() {
            guard let t = state.pendingTimer else { return }
            state.pendingTimer = nil
            t.fire()
        }

        func finishRun(_ code: Int32 = 0) {
            guard let done = state.activeCompletion else { return }
            state.activeCompletion = nil
            done(code)
        }
    }

    // 1. Startup snapshot does not trigger
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        assertEq(h.runs.count, 0, "1. startup no-op")
        assertEq(h.pendingTimer == nil, true, "1. no timer at startup")
    }

    // 2. Plug external display while awake -> settles 3.5s -> triggers once
    do {
        let h = Harness(initialExternal: [])
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        assertEq(h.pendingTimer?.delay, 3.5, "2. awake settle delay")
        assertEq(h.runs.count, 0, "2. waits for settle")
        h.fireTimer()
        assertEq(h.runs, [["EXT-1"]], "2. runs after settle")
        h.finishRun()
    }

    // 3. Unplug external display while awake -> triggers once
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.fireTimer()
        assertEq(h.runs, [[]], "3. unplug triggers")
        h.finishRun()
    }

    // 4. Clamshell lid close/open (built-in disappears/reappears, external unchanged) -> no trigger
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onDisplayReconfig(detail: "remove|disabled")
        h.fireTimer()
        assertEq(h.runs.count, 0, "4. clamshell lid close ignored")
        h.engine.onDisplayReconfig(detail: "add|enabled")
        h.fireTimer()
        assertEq(h.runs.count, 0, "4. clamshell lid open ignored")
    }

    // 5. BetterDisplay HiDPI mode tweak or 1s DP flicker -> no trigger
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add|setMode")
        h.fireTimer()
        assertEq(h.runs.count, 0, "5. brief flicker / HiDPI tweak ignored")
    }

    // 6. Normal sleep at desk -> monitor drops during sleep -> wake & unlock at desk -> no trigger
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onScreensDidSleep()
        h.engine.onWillSleep()
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.engine.onScreenLocked()
        h.engine.onDidWake()
        assertEq(h.pendingTimer == nil, true, "6. waits while locked/screen asleep")
        h.engine.onScreensDidWake()
        assertEq(h.pendingTimer == nil, true, "6. still waits while locked")
        h.engine.onScreenUnlocked()
        assertEq(h.pendingTimer?.delay, 5.0, "6. uses wake settle delay")
        // Monitor finishes waking from DP standby during settle window
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        h.fireTimer()
        assertEq(h.runs.count, 0, "6. wake at desk with same monitor does not trigger")
    }

    // 7. Screen-only sleep at desk -> monitor goes standby -> screen wakes -> no trigger
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onScreensDidSleep()
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.engine.onScreensDidWake()
        h.external = ["EXT-1"]
        h.fireTimer()
        assertEq(h.runs.count, 0, "7. screen-sleep standby ignored")
    }

    // 8. Slept at desk -> unplugged while asleep -> woke & unlocked on couch -> triggers after unlock
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onScreensDidSleep()
        h.engine.onWillSleep()
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.engine.onScreenLocked()
        h.engine.onDidWake()
        h.engine.onScreensDidWake()
        assertEq(h.runs.count, 0, "8. does not run while locked")
        h.engine.onScreenUnlocked()
        assertEq(h.pendingTimer?.delay, 5.0, "8. arms wake settle after unlock")
        h.fireTimer()
        assertEq(h.runs, [[]], "8. triggers once unlocked on couch")
        h.finishRun()
    }

    // 9. DarkWake (didWake with all displays still asleep) -> does not trigger or corrupt state
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onWillSleep()
        h.external = []
        h.sessionBlocked = true
        h.engine.onDidWake()
        assertEq(h.pendingTimer == nil, true, "9. DarkWake blocked")
        h.engine.onWillSleep()
        // Real wake back at desk
        h.sessionBlocked = false
        h.external = ["EXT-1"]
        h.engine.onDidWake()
        h.fireTimer()
        assertEq(h.runs.count, 0, "9. DarkWake did not corrupt pre-sleep state")
    }

    // 10. Display changes mid-run -> schedules one clean follow-up after exit
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        h.fireTimer()
        assertEq(h.runs, [[]], "10. initial unplug run started")
        // External monitor comes online while custom_wake is still running
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        h.fireTimer()
        assertEq(h.runs.count, 1, "10. does not overlap running command")
        h.finishRun()
        assertEq(h.pendingTimer?.delay, 3.5, "10. schedules follow-up on exit")
        h.fireTimer()
        assertEq(h.runs, [[], ["EXT-1"]], "10. follow-up runs for new display state")
        h.finishRun()
    }

    // 11. Display plugged in while screen locked (no sleep) -> waits until unlocked
    do {
        let h = Harness(initialExternal: [])
        h.engine.onScreenLocked()
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        assertEq(h.pendingTimer == nil, true, "11. deferred while locked")
        h.engine.onScreenUnlocked()
        h.fireTimer()
        assertEq(h.runs, [["EXT-1"]], "11. runs after unlock")
        h.finishRun()
    }

    // 12. Dry-run logs and updates state without executing command
    do {
        let h = Harness(initialExternal: [], dryRun: true)
        h.external = ["EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        h.fireTimer()
        assertEq(h.runs.count, 0, "12. dry-run does not execute command")
        assertEq(h.engine.lastSettledExternal, ["EXT-1"], "12. dry-run updates settled state")
    }

    // 13. Early built-in reconfig right after wake/unlock does not shorten wakeSettleDelay
    do {
        let h = Harness(initialExternal: ["EXT-1"])
        h.engine.onWillSleep()
        h.external = []
        h.engine.onScreenLocked()
        h.engine.onDidWake()
        h.engine.onScreenUnlocked()
        assertEq(h.pendingTimer?.delay, 5.0, "13. wake settle starts at 5.0s")
        h.engine.onDisplayReconfig(detail: "setMode")
        assertEq(h.pendingTimer?.delay, 5.0, "13. early reconfig keeps 5.0s wake delay")
        h.external = ["EXT-1"]
        h.fireTimer()
        assertEq(h.runs.count, 0, "13. no false trigger after wake window")
        // Next normal awake reconfig uses 3.5s again
        h.external = []
        h.engine.onDisplayReconfig(detail: "remove")
        assertEq(h.pendingTimer?.delay, 3.5, "13. returns to 3.5s after wake window")
    }

    // 14. Suppressed display change (e.g. dock unplug where USB also changed):
    // updates settled state without running secondary command; subsequent
    // display-only change runs normally.
    do {
        let h = Harness(initialExternal: ["BUILTIN", "EXT-1"])
        h.suppressed = true
        h.external = ["BUILTIN"]
        h.engine.onDisplayReconfig(detail: "remove")
        h.fireTimer()
        assertEq(h.runs.count, 0, "14. suppressed display change does not run command")
        assertEq(h.engine.lastSettledExternal, ["BUILTIN"], "14. suppressed change still updates settled state")
        // Later: monitor switches back from Xbox while Babyface stays attached
        h.suppressed = false
        h.external = ["BUILTIN", "EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        h.fireTimer()
        assertEq(h.runs, [["BUILTIN", "EXT-1"]], "14. display-only change runs once unsuppressed")
        h.finishRun()
    }

    // 15. Display-only switch (Xbox takes external monitor while Babyface stays
    // attached): triggers on removal and again when switched back
    do {
        let h = Harness(initialExternal: ["BUILTIN", "EXT-1"])
        h.external = ["BUILTIN"]
        h.engine.onDisplayReconfig(detail: "remove")
        h.fireTimer()
        assertEq(h.runs, [["BUILTIN"]], "15. monitor to Xbox triggers reload")
        h.finishRun()
        h.external = ["BUILTIN", "EXT-1"]
        h.engine.onDisplayReconfig(detail: "add")
        h.fireTimer()
        assertEq(h.runs, [["BUILTIN"], ["BUILTIN", "EXT-1"]], "15. monitor back from Xbox triggers reload")
        h.finishRun()
    }

    if failures == 0 {
        print("ok    display_watcher --self-test: all 15 scenarios passed")
        return 0
    }
    return 1
}

// ── floating non-activating HUD pill + dimmed backdrop (--hud) ──────────────
// Covers every connected display with a 73 % dark dimming veil (level
// .screenSaver) and centres a crisp undimmed status pill right above it
// (.screenSaver + 1). Both panels are non-activating and click-through, so
// they never steal keyboard focus, never get managed by yabai, and cannot be
// muted by Do Not Disturb.
//   SIGTERM → switches to doneMessage (green dot) for 0.9 s, then exits
//   SIGINT  → exits immediately
//   --hud-flash <sec> → starts directly in green "done" state and auto-exits

final class HudController {
    private var message: String
    private let doneMessage: String
    private let dimAlpha: CGFloat
    private let displayUUID: String?
    private let currentSpaceOnly: Bool
    private var isDone: Bool
    private var panels: [NSPanel] = []

    init(
        message: String,
        doneMessage: String,
        dimAlpha: CGFloat,
        initialDone: Bool = false,
        displayUUID: String? = nil,
        currentSpaceOnly: Bool = false
    ) {
        self.message = message
        self.doneMessage = doneMessage
        self.dimAlpha = dimAlpha
        self.displayUUID = displayUUID
        self.currentSpaceOnly = currentSpaceOnly
        self.isDone = initialDone
    }

    private func screenUUID(_ screen: NSScreen) -> String? {
        guard let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            return nil
        }
        let id = CGDirectDisplayID(num.uint32Value)
        guard let cfUUID = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue(),
              let cfStr = CFUUIDCreateString(nil, cfUUID) else {
            return nil
        }
        return cfStr as String
    }

    func show() {
        rebuild()
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.rebuild()
        }
    }

    func markDoneAndExit() {
        guard !isDone else { return }
        isDone = true
        message = doneMessage
        rebuild()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            exit(0)
        }
    }

    private func rebuild() {
        for p in panels { p.orderOut(nil) }
        panels.removeAll()

        let font = NSFont.systemFont(ofSize: 18, weight: .medium)
        let textSize = (message as NSString).size(withAttributes: [.font: font])
        let padX: CGFloat = 26
        let dotSize: CGFloat = 12   // macOS traffic-light diameter
        let gap: CGFloat = 14
        let width = ceil(padX * 2 + dotSize + gap + textSize.width + 8)
        let height: CGFloat = 54

        // Apple macOS traffic-light yellow (#FEBC2E) & green (#28C840)
        let trafficYellow = NSColor(srgbRed: 0xFE / 255.0, green: 0xBC / 255.0, blue: 0x2E / 255.0, alpha: 1.0).cgColor
        let trafficGreen  = NSColor(srgbRed: 0x28 / 255.0, green: 0xC8 / 255.0, blue: 0x40 / 255.0, alpha: 1.0).cgColor
        let dotColor = isDone ? trafficGreen : trafficYellow

        let dimLevel = NSWindow.Level.screenSaver
        let pillLevel = NSWindow.Level(rawValue: dimLevel.rawValue + 1)

        let targetScreens: [NSScreen]
        if let wanted = displayUUID?.uppercased(), !wanted.isEmpty {
            let matched = NSScreen.screens.filter { screenUUID($0)?.uppercased() == wanted }
            if !matched.isEmpty {
                targetScreens = matched
            } else if let fallback = NSScreen.main ?? NSScreen.screens.first {
                targetScreens = [fallback]
            } else {
                targetScreens = []
            }
        } else {
            targetScreens = NSScreen.screens
        }

        let behavior: NSWindow.CollectionBehavior = currentSpaceOnly
            ? [.fullScreenAuxiliary, .stationary, .ignoresCycle]
            : [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        for screen in targetScreens {
            let sf = screen.frame

            // 1. Full-screen 73 % dimmed backdrop (covers menu bar / notch too)
            if dimAlpha > 0 {
                let dimPanel = NSPanel(
                    contentRect: sf,
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered,
                    defer: false
                )
                dimPanel.level = dimLevel
                dimPanel.isOpaque = false
                dimPanel.backgroundColor = NSColor(white: 0.0, alpha: dimAlpha)
                dimPanel.hasShadow = false
                dimPanel.ignoresMouseEvents = true
                dimPanel.hidesOnDeactivate = false
                dimPanel.collectionBehavior = behavior
                dimPanel.orderFrontRegardless()
                panels.append(dimPanel)
            }

            // 2. Undimmed floating pill near the top-centre of the display above the veil
            let vf = screen.visibleFrame
            let x = round(vf.midX - width / 2)
            let y = round(vf.maxY - height - 48)
            let frame = NSRect(x: x, y: y, width: width, height: height)

            let panel = NSPanel(
                contentRect: frame,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.level = pillLevel
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.collectionBehavior = behavior

            let bg = NSVisualEffectView(frame: NSRect(x: 0, y: 0, width: width, height: height))
            bg.material = .hudWindow
            bg.blendingMode = .behindWindow
            bg.state = .active
            bg.appearance = NSAppearance(named: .darkAqua)
            bg.wantsLayer = true
            bg.layer?.cornerRadius = height / 2
            bg.layer?.masksToBounds = true
            bg.layer?.borderWidth = 1
            bg.layer?.borderColor = NSColor(white: 1.0, alpha: 0.24).cgColor

            // Animated traffic-light dot layer centred at (padX + dotSize/2, height/2)
            let dotLayer = CALayer()
            dotLayer.bounds = CGRect(x: 0, y: 0, width: dotSize, height: dotSize)
            dotLayer.position = CGPoint(x: padX + dotSize / 2, y: height / 2)
            dotLayer.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            dotLayer.cornerRadius = dotSize / 2
            dotLayer.backgroundColor = dotColor
            dotLayer.shadowColor = dotColor
            dotLayer.shadowOffset = .zero
            dotLayer.shadowRadius = isDone ? 8 : 6
            dotLayer.shadowOpacity = isDone ? 0.85 : 0.7

            if isDone {
                // Pop smoothly into a larger traffic-light green dot when ready
                let finalScale: CGFloat = 1.45
                dotLayer.transform = CATransform3DMakeScale(finalScale, finalScale, 1.0)
                let pop = CASpringAnimation(keyPath: "transform.scale")
                pop.fromValue = 0.85
                pop.toValue = finalScale
                pop.mass = 0.8
                pop.stiffness = 240
                pop.damping = 11
                pop.duration = pop.settlingDuration
                dotLayer.add(pop, forKey: "readyPop")
            } else {
                // Gentle pulsating traffic-light yellow while working
                let scalePulse = CABasicAnimation(keyPath: "transform.scale")
                scalePulse.fromValue = 0.82
                scalePulse.toValue = 1.15

                let opacityPulse = CABasicAnimation(keyPath: "opacity")
                opacityPulse.fromValue = 0.55
                opacityPulse.toValue = 1.0

                let group = CAAnimationGroup()
                group.animations = [scalePulse, opacityPulse]
                group.duration = 0.85
                group.autoreverses = true
                group.repeatCount = .infinity
                group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                dotLayer.add(group, forKey: "waitPulse")
            }
            bg.layer?.addSublayer(dotLayer)

            let label = NSTextField(labelWithString: message)
            label.font = font
            label.textColor = .white
            label.alignment = .left
            let labelY = round((height - textSize.height) / 2)
            label.frame = NSRect(x: padX + dotSize + gap, y: labelY, width: ceil(textSize.width + 8), height: ceil(textSize.height))
            bg.addSubview(label)

            panel.contentView = bg
            panel.orderFrontRegardless()

            panels.append(panel)
        }
    }
}

func runHud(
    message: String,
    doneMessage: String,
    dimAlpha: CGFloat,
    timeout: TimeInterval,
    flashDuration: TimeInterval?,
    displayUUID: String?,
    currentSpaceOnly: Bool
) -> Never {
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)

    let hud = HudController(
        message: message,
        doneMessage: doneMessage,
        dimAlpha: dimAlpha,
        initialDone: flashDuration != nil,
        displayUUID: displayUUID,
        currentSpaceOnly: currentSpaceOnly
    )
    hud.show()

    signal(SIGTERM, SIG_IGN)
    signal(SIGINT, SIG_IGN)
    let termSrc = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
    if let flash = flashDuration {
        termSrc.setEventHandler { exit(0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + flash) {
            exit(0)
        }
    } else {
        termSrc.setEventHandler { hud.markDoneAndExit() }
        // Safety cap: never stay on screen if the parent script was kill -9'd.
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
            exit(0)
        }
    }
    termSrc.resume()
    let intSrc = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
    intSrc.setEventHandler { exit(0) }
    intSrc.resume()

    _ = (termSrc, intSrc)
    app.run()
    exit(0)
}

// ── CLI parsing ─────────────────────────────────────────────────────────────

func printUsage() {
    print("""
    Usage: display_watcher [options] <command> [args...]
      --watch usb|displays       what to watch (default: usb — RME Babyface)
      --on-display-change <cmd>  shell command to run on display-only changes in
                                 --watch usb mode (skipped when USB also changes)
      --usb-vendor <id>          USB vendor ID in --watch usb (default: 10809 / RME)
      --usb-match <substring>    USB product name substring (default: Babyface)
      --dry-run                  log decisions without running <command>
      --settle-delay <sec>       debounce after awake changes (default: 3.5)
      --wake-settle-delay <sec>  debounce after wake / screen-wake / unlock (default: 5.0)
      --hud [message]            show dimmed backdrop + status pill until SIGTERM
      --hud-done <message>       brief confirmation text shown on SIGTERM (default: done)
      --hud-dim <0.0-1.0>        background dim opacity for --hud (default: 0.73)
      --hud-flash <sec>          show green pill immediately and auto-exit after <sec>
      --hud-display <uuid>       show --hud only on the display with this UUID
      --hud-current-space        show --hud only on the current space (omit all-spaces)
      --hud-timeout <sec>        safety auto-exit for --hud (default: 120)
      --print-displays           print current online displays and exit
      --print-usb                print matching attached USB devices and exit
      --self-test                run built-in state-machine tests and exit
      --help                     show this help
    """)
}

setbuf(stdout, nil)
setbuf(stderr, nil)

enum WatchMode: String {
    case usb
    case displays
}

var watchMode: WatchMode = .usb
var displayChangeCommand: String? = nil
var usbVendorId: Int = defaultRmeVendorId
var usbNameMatch = "Babyface"
var dryRun = false
var settleDelay: TimeInterval = 3.5
var wakeSettleDelay: TimeInterval = 5.0
var hudMode = false
var hudMessage = "switching maqOS audio : please wait"
var hudDoneMessage = "done"
var hudDimAlpha: CGFloat = 0.73
var hudFlash: TimeInterval? = nil
var hudDisplayUUID: String? = nil
var hudCurrentSpace = false
var hudTimeout: TimeInterval = 120
var commandArgs: [String] = []

var i = 1
let argv = CommandLine.arguments
while i < argv.count {
    let arg = argv[i]
    switch arg {
    case "--watch":
        i += 1
        guard i < argv.count, let mode = WatchMode(rawValue: argv[i]) else {
            fputs("display_watcher: invalid --watch (expected usb or displays)\n", stderr)
            exit(2)
        }
        watchMode = mode
    case "--on-display-change":
        i += 1
        guard i < argv.count, !argv[i].isEmpty else {
            fputs("display_watcher: missing --on-display-change command\n", stderr)
            exit(2)
        }
        displayChangeCommand = argv[i]
    case "--usb-vendor":
        i += 1
        guard i < argv.count, let v = Int(argv[i]), v > 0 else {
            fputs("display_watcher: invalid --usb-vendor\n", stderr)
            exit(2)
        }
        usbVendorId = v
    case "--usb-match":
        i += 1
        guard i < argv.count else {
            fputs("display_watcher: missing --usb-match value\n", stderr)
            exit(2)
        }
        usbNameMatch = argv[i]
    case "--dry-run":
        dryRun = true
    case "--settle-delay":
        i += 1
        guard i < argv.count, let v = Double(argv[i]), v >= 0 else {
            fputs("display_watcher: invalid --settle-delay\n", stderr)
            exit(2)
        }
        settleDelay = v
    case "--wake-settle-delay":
        i += 1
        guard i < argv.count, let v = Double(argv[i]), v >= 0 else {
            fputs("display_watcher: invalid --wake-settle-delay\n", stderr)
            exit(2)
        }
        wakeSettleDelay = v
    case "--hud":
        hudMode = true
        if i + 1 < argv.count && !argv[i + 1].hasPrefix("-") {
            i += 1
            hudMessage = argv[i]
        }
    case "--hud-done":
        i += 1
        guard i < argv.count else {
            fputs("display_watcher: missing --hud-done text\n", stderr)
            exit(2)
        }
        hudDoneMessage = argv[i]
    case "--hud-dim":
        i += 1
        guard i < argv.count, let v = Double(argv[i]), v >= 0, v <= 1 else {
            fputs("display_watcher: invalid --hud-dim (expected 0.0..1.0)\n", stderr)
            exit(2)
        }
        hudDimAlpha = CGFloat(v)
    case "--hud-flash":
        i += 1
        guard i < argv.count, let v = Double(argv[i]), v > 0 else {
            fputs("display_watcher: invalid --hud-flash (expected seconds > 0)\n", stderr)
            exit(2)
        }
        hudFlash = v
    case "--hud-display":
        i += 1
        guard i < argv.count, !argv[i].isEmpty else {
            fputs("display_watcher: missing --hud-display UUID\n", stderr)
            exit(2)
        }
        hudDisplayUUID = argv[i]
    case "--hud-current-space":
        hudCurrentSpace = true
    case "--hud-timeout":
        i += 1
        guard i < argv.count, let v = Double(argv[i]), v > 0 else {
            fputs("display_watcher: invalid --hud-timeout\n", stderr)
            exit(2)
        }
        hudTimeout = v
    case "--print-displays":
        let ds = currentDisplays()
        if ds.isEmpty {
            print("(no online displays reported)")
        } else {
            for d in ds {
                print(String(
                    format: "id=%u uuid=%@ builtin=%@ asleep=%@ mirror=%@ size=%dx%d vendor=0x%04x model=0x%04x",
                    d.id, d.uuid, d.isBuiltin ? "yes" : "no", d.isAsleep ? "yes" : "no",
                    d.isInMirrorSet ? "yes" : "no", d.width, d.height, d.vendor, d.model
                ))
            }
        }
        exit(0)
    case "--print-usb":
        let devs = currentUsbTargets(vendorId: usbVendorId, nameContains: usbNameMatch)
        if devs.isEmpty {
            print("(no matching USB devices)")
        } else {
            for d in devs {
                print(String(
                    format: "vendor=0x%04x name=\"%@\" serial=%@",
                    d.vendorId, d.productName, d.serial.isEmpty ? "none" : d.serial
                ))
            }
        }
        exit(0)
    case "--self-test":
        exit(runSelfTests())
    case "--help", "-h":
        printUsage()
        exit(0)
    case "--":
        commandArgs.append(contentsOf: argv[(i + 1)...])
        i = argv.count
    default:
        if arg.hasPrefix("-") && commandArgs.isEmpty {
            fputs("display_watcher: unknown option \(arg)\n", stderr)
            printUsage()
            exit(2)
        }
        commandArgs.append(contentsOf: argv[i...])
        i = argv.count
    }
    i += 1
}

if hudMode {
    runHud(
        message: hudMessage,
        doneMessage: hudDoneMessage,
        dimAlpha: hudDimAlpha,
        timeout: hudTimeout,
        flashDuration: hudFlash,
        displayUUID: hudDisplayUUID,
        currentSpaceOnly: hudCurrentSpace
    )
}

guard let commandPath = commandArgs.first else {
    printUsage()
    exit(2)
}
if displayChangeCommand != nil && watchMode != .usb {
    fputs("display_watcher: --on-display-change is only valid with --watch usb\n", stderr)
    exit(2)
}
let extraArgs = Array(commandArgs.dropFirst())
let commandDesc = commandArgs.joined(separator: " ")

// ── live wiring ─────────────────────────────────────────────────────────────

// Connect to WindowServer without a Dock icon or menu bar so NSWorkspace and
// CoreGraphics display reconfiguration callbacks are delivered reliably.
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

let targetLabel = (watchMode == .usb) ? "babyface usb" : "external displays"
let queryTarget: () -> Set<String> = (watchMode == .usb)
    ? { currentUsbIds(vendorId: usbVendorId, nameContains: usbNameMatch) }
    : currentExternalUUIDs

let engine = DisplayWatcherEngine(
    settleDelay: settleDelay,
    wakeSettleDelay: wakeSettleDelay,
    dryRun: dryRun,
    commandDescription: commandDesc,
    targetLabel: targetLabel,
    initialLocked: querySessionLockedOrOffConsole(),
    queryExternal: queryTarget,
    querySessionBlocked: { querySessionLockedOrOffConsole() || allDisplaysAsleep() },
    scheduleTimer: { delay, cb in
        let item = DispatchWorkItem(block: cb)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
        return { item.cancel() }
    },
    runCommand: { completion in
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: commandPath)
        proc.arguments = extraArgs
        proc.terminationHandler = { p in
            DispatchQueue.main.async {
                completion(p.terminationStatus)
            }
        }
        do {
            try proc.run()
        } catch {
            logLine("ERROR: failed to launch \(commandDesc): \(error.localizedDescription)")
            DispatchQueue.main.async {
                completion(-1)
            }
        }
    },
    log: logLine
)

let axTrusted = AXIsProcessTrusted()
logLine(
    "started (watch=\(watchMode.rawValue), dryRun=\(dryRun), settle=\(String(format: "%.1f", settleDelay))s, " +
    "wakeSettle=\(String(format: "%.1f", wakeSettleDelay))s, cmd=\(commandDesc), " +
    "accessibility=\(axTrusted)) " +
    "— initial \(targetLabel): [\(formatUUIDSet(engine.lastSettledExternal))]"
)
if !axTrusted {
    logLine(
        "WARNING: Accessibility not granted — custom_wake's cliclick and close_soundid " +
        "(System Events) will fail until display_watcher is re-enabled in " +
        "System Settings -> Privacy & Security -> Accessibility"
    )
}

let enginePtr = Unmanaged.passUnretained(engine).toOpaque()
var displayEngine: DisplayWatcherEngine? = nil
var displayEnginePtr: UnsafeMutableRawPointer? = nil
if let dispCmd = displayChangeCommand {
    let eng = DisplayWatcherEngine(
        settleDelay: settleDelay,
        wakeSettleDelay: wakeSettleDelay,
        dryRun: dryRun,
        commandDescription: dispCmd,
        targetLabel: "displays",
        initialLocked: querySessionLockedOrOffConsole(),
        queryExternal: currentAllDisplayUUIDs,
        querySessionBlocked: { querySessionLockedOrOffConsole() || allDisplaysAsleep() },
        shouldSuppress: {
            engine.isRunning
                || queryTarget() != engine.lastSettledExternal
                || FileManager.default.fileExists(atPath: "/tmp/custom_wake.lock")
        },
        scheduleTimer: { delay, cb in
            let item = DispatchWorkItem(block: cb)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return { item.cancel() }
        },
        runCommand: { completion in
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/sh")
            proc.arguments = ["-c", dispCmd]
            proc.terminationHandler = { p in
                DispatchQueue.main.async {
                    completion(p.terminationStatus)
                }
            }
            do {
                try proc.run()
            } catch {
                logLine("ERROR: failed to launch display-change cmd (\(dispCmd)): \(error.localizedDescription)")
                DispatchQueue.main.async {
                    completion(-1)
                }
            }
        },
        log: logLine
    )
    displayEngine = eng
    displayEnginePtr = Unmanaged.passUnretained(eng).toOpaque()
    logLine("display-only hook active (cmd=\(dispCmd)) — initial displays: [\(formatUUIDSet(eng.lastSettledExternal))]")
}
var usbNotifyPort: IONotificationPortRef?
var usbMatchedIter: io_iterator_t = 0
var usbRemovedIter: io_iterator_t = 0

let reconfigCallback: CGDisplayReconfigurationCallBack = { display, flags, userInfo in
    guard !flags.contains(.beginConfigurationFlag), let userInfo = userInfo else { return }
    let eng = Unmanaged<DisplayWatcherEngine>.fromOpaque(userInfo).takeUnretainedValue()
    let detail = "display id=\(display) \(describeFlags(flags))"
    DispatchQueue.main.async {
        eng.onDisplayReconfig(detail: detail)
    }
}

func drainUsbIterator(_ iter: io_iterator_t) -> [String] {
    var names: [String] = []
    var service = IOIteratorNext(iter)
    while service != 0 {
        let name = usbStringProperty(service, keys: ["USB Product Name", "kUSBProductString"])
        names.append(name.isEmpty ? "usb" : name)
        IOObjectRelease(service)
        service = IOIteratorNext(iter)
    }
    return names
}

let usbAddCallback: IOServiceMatchingCallback = { refcon, iter in
    let names = drainUsbIterator(iter)
    guard let refcon = refcon, !names.isEmpty else { return }
    let eng = Unmanaged<DisplayWatcherEngine>.fromOpaque(refcon).takeUnretainedValue()
    let detail = "usb-add: \(names.joined(separator: ", "))"
    DispatchQueue.main.async {
        eng.onDisplayReconfig(detail: detail)
    }
}

let usbRemoveCallback: IOServiceMatchingCallback = { refcon, iter in
    let names = drainUsbIterator(iter)
    guard let refcon = refcon, !names.isEmpty else { return }
    let eng = Unmanaged<DisplayWatcherEngine>.fromOpaque(refcon).takeUnretainedValue()
    let detail = "usb-remove: \(names.joined(separator: ", "))"
    DispatchQueue.main.async {
        eng.onDisplayReconfig(detail: detail)
    }
}

switch watchMode {
case .displays:
    let regStatus = CGDisplayRegisterReconfigurationCallback(reconfigCallback, enginePtr)
    if regStatus != .success {
        logLine("WARNING: CGDisplayRegisterReconfigurationCallback returned \(regStatus.rawValue)")
    }
case .usb:
    if let port = IONotificationPortCreate(kIOMainPortDefault) {
        usbNotifyPort = port
        let src = IONotificationPortGetRunLoopSource(port).takeUnretainedValue()
        CFRunLoopAddSource(CFRunLoopGetMain(), src, .defaultMode)

        if let addDict = usbMatchingDict(vendorId: usbVendorId) {
            let kr = IOServiceAddMatchingNotification(port, kIOMatchedNotification, addDict, usbAddCallback, enginePtr, &usbMatchedIter)
            if kr == KERN_SUCCESS {
                _ = drainUsbIterator(usbMatchedIter)   // arm notification
            } else {
                logLine("WARNING: IOServiceAddMatchingNotification(add) returned \(kr)")
            }
        }
        if let remDict = usbMatchingDict(vendorId: usbVendorId) {
            let kr = IOServiceAddMatchingNotification(port, kIOTerminatedNotification, remDict, usbRemoveCallback, enginePtr, &usbRemovedIter)
            if kr == KERN_SUCCESS {
                _ = drainUsbIterator(usbRemovedIter)   // arm notification
            } else {
                logLine("WARNING: IOServiceAddMatchingNotification(remove) returned \(kr)")
            }
        }
    } else {
        logLine("ERROR: IONotificationPortCreate failed")
    }
    if let dispPtr = displayEnginePtr {
        let regStatus = CGDisplayRegisterReconfigurationCallback(reconfigCallback, dispPtr)
        if regStatus != .success {
            logLine("WARNING: CGDisplayRegisterReconfigurationCallback (display hook) returned \(regStatus.rawValue)")
        }
    }
}

let wsCenter = NSWorkspace.shared.notificationCenter
wsCenter.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
    engine.onWillSleep()
    displayEngine?.onWillSleep()
}
wsCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
    engine.onDidWake()
    displayEngine?.onDidWake()
}
wsCenter.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { _ in
    engine.onScreensDidSleep()
    displayEngine?.onScreensDidSleep()
}
wsCenter.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { _ in
    engine.onScreensDidWake()
    displayEngine?.onScreensDidWake()
}

let distCenter = DistributedNotificationCenter.default()
distCenter.addObserver(forName: NSNotification.Name("com.apple.screenIsLocked"), object: nil, queue: .main) { _ in
    engine.onScreenLocked()
    displayEngine?.onScreenLocked()
}
distCenter.addObserver(forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main) { _ in
    engine.onScreenUnlocked()
    displayEngine?.onScreenUnlocked()
}

// Graceful shutdown on SIGTERM / SIGINT (e.g. launchctl bootout)
signal(SIGTERM, SIG_IGN)
signal(SIGINT, SIG_IGN)
let termSources = [SIGTERM, SIGINT].map { sig -> DispatchSourceSignal in
    let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
    src.setEventHandler {
        logLine("stopping (signal \(sig))")
        if watchMode == .displays {
            CGDisplayRemoveReconfigurationCallback(reconfigCallback, enginePtr)
        }
        if let dispPtr = displayEnginePtr {
            CGDisplayRemoveReconfigurationCallback(reconfigCallback, dispPtr)
        }
        if usbMatchedIter != 0 { IOObjectRelease(usbMatchedIter) }
        if usbRemovedIter != 0 { IOObjectRelease(usbRemovedIter) }
        if let port = usbNotifyPort { IONotificationPortDestroy(port) }
        exit(0)
    }
    src.resume()
    return src
}
_ = termSources

app.run()

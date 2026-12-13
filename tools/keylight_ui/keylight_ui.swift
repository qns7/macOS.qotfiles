// ─────────────────────────────────────────────────────────────────────────────
// keylight_ui — tiny native macOS floating control panel for an Elgato Key Light.
//
// Why a standalone AppKit helper instead of Elgato Control Center:
//   • opens centred on the built-in display (even when launched from an external
//     monitor at the desk), using the same 19 px notch/bar offset as lib/common.sh
//   • true always-on-top (.floating) on the built-in display's current space only
//   • needs zero Accessibility or Automation permissions
//   • talks directly to the Key Light REST API ($KEYLIGHT_URL) with automatic
//     Bonjour (_elg._tcp.) fallback if IPv4 refuses or DHCP changes the IP
//   • updates the sketchybar `elgato` item on exit regardless of how it closes
//     (ctrl + cmd - q, Cmd+Q, Cmd+W, Esc, red close button, or ELG click)
//
// Built by:   install.sh (swiftc -O)
// Started by: sketchybar/plugins/click_elgato.sh
// ─────────────────────────────────────────────────────────────────────────────
import AppKit
import CoreGraphics
import Foundation

// ── config & conversion helpers ─────────────────────────────────────────────

struct Config {
    var primaryURL: URL = URL(string: "http://192.168.178.42:9123/elgato/lights")!
    var yOffset: CGFloat = 19
    var sketchybarItem: String? = nil
    var selfTest: Bool = false
}

func parseArgs(_ args: [String]) -> Config {
    var cfg = Config()
    var i = 1
    while i < args.count {
        switch args[i] {
        case "--url":
            if i + 1 < args.count, let u = URL(string: args[i + 1]) {
                cfg.primaryURL = u
                i += 1
            }
        case "--y-offset":
            if i + 1 < args.count, let v = Double(args[i + 1]) {
                cfg.yOffset = CGFloat(v)
                i += 1
            }
        case "--sketchybar-item":
            if i + 1 < args.count {
                cfg.sketchybarItem = args[i + 1]
                i += 1
            }
        case "--self-test":
            cfg.selfTest = true
        default:
            break
        }
        i += 1
    }
    return cfg
}

// Elgato Key Light mireds: 143 (7000 K cool) .. 344 (2900 K warm).
let kMinMired = 143
let kMaxMired = 344
let kMinBrightness = 3
let kMaxBrightness = 100

func miredToKelvin(_ mired: Int) -> Int {
    let clamped = max(kMinMired, min(kMaxMired, mired))
    let raw = 1_000_000.0 / Double(clamped)
    return Int((raw / 50.0).rounded()) * 50
}

func centeredOrigin(screenFrame: CGRect, windowSize: CGSize, isBuiltin: Bool, yOffset: CGFloat) -> CGPoint {
    let x = floor(screenFrame.minX + (screenFrame.width - windowSize.width) / 2.0)
    let dy = isBuiltin ? yOffset : 0
    // AppKit Y increases upward: shifting the usable centre down below the notch subtracts yOffset.
    let y = floor(screenFrame.minY + (screenFrame.height - windowSize.height) / 2.0 - dy)
    return CGPoint(x: x, y: y)
}

struct LightState: Equatable {
    var on: Bool
    var brightness: Int
    var temperature: Int
}

func parseLightState(from data: Data) -> LightState? {
    guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let lights = obj["lights"] as? [[String: Any]],
          let first = lights.first else {
        return nil
    }
    let onInt = (first["on"] as? Int) ?? ((first["on"] as? Bool) == true ? 1 : 0)
    let brightness = first["brightness"] as? Int ?? 20
    let temperature = first["temperature"] as? Int ?? 250
    return LightState(
        on: onInt != 0,
        brightness: max(kMinBrightness, min(kMaxBrightness, brightness)),
        temperature: max(kMinMired, min(kMaxMired, temperature))
    )
}

func encodeLightPatch(_ patch: [String: Any]) -> Data? {
    try? JSONSerialization.data(withJSONObject: ["lights": [patch]], options: [])
}

// ── Key Light client (primary URL + Bonjour _elg._tcp. fallback) ────────────

final class KeyLightClient: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    private var activeURL: URL
    private let primaryURL: URL
    private let session: URLSession
    private let browser = NetServiceBrowser()
    private var resolvingServices: [NetService] = []
    private var discoveredURL: URL?

    var onState: ((LightState, String) -> Void)?
    var onOffline: (() -> Void)?

    private var pendingPatch: [String: Any] = [:]
    private var throttleTimer: Timer?
    private var inFlightPut = false
    private var hasConnected = false

    init(primaryURL: URL) {
        self.primaryURL = primaryURL
        self.activeURL = primaryURL
        let sc = URLSessionConfiguration.ephemeral
        sc.timeoutIntervalForRequest = 2.0
        sc.timeoutIntervalForResource = 3.0
        self.session = URLSession(configuration: sc)
        super.init()
        self.browser.delegate = self
    }

    func start() {
        browser.searchForServices(ofType: "_elg._tcp.", inDomain: "local.")
        fetchState()
    }

    func stop() {
        throttleTimer?.invalidate()
        throttleTimer = nil
        browser.stop()
        resolvingServices.forEach { $0.stop() }
        resolvingServices.removeAll()
    }

    func fetchState() {
        requestGET(url: activeURL, allowFallback: true)
    }

    private func requestGET(url: URL, allowFallback: Bool) {
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        session.dataTask(with: req) { [weak self] data, resp, _ in
            guard let self = self else { return }
            if let http = resp as? HTTPURLResponse, http.statusCode == 200,
               let data = data, let state = parseLightState(from: data) {
                DispatchQueue.main.async {
                    self.activeURL = url
                    self.hasConnected = true
                    self.onState?(state, url.host ?? "KeyLight")
                }
                return
            }
            DispatchQueue.main.async {
                if allowFallback, let alt = self.discoveredURL, alt != url {
                    self.requestGET(url: alt, allowFallback: false)
                } else {
                    self.onOffline?()
                }
            }
        }.resume()
    }

    func sendPatch(_ patch: [String: Any], immediate: Bool = false) {
        for (k, v) in patch { pendingPatch[k] = v }
        if immediate {
            throttleTimer?.invalidate()
            throttleTimer = nil
            flushPatch()
            return
        }
        if throttleTimer == nil {
            throttleTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: false) { [weak self] _ in
                self?.throttleTimer = nil
                self?.flushPatch()
            }
        }
    }

    private func flushPatch() {
        guard !pendingPatch.isEmpty else { return }
        if inFlightPut {
            if throttleTimer == nil {
                throttleTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: false) { [weak self] _ in
                    self?.throttleTimer = nil
                    self?.flushPatch()
                }
            }
            return
        }
        let patch = pendingPatch
        pendingPatch.removeAll()
        guard let body = encodeLightPatch(patch) else { return }
        inFlightPut = true
        sendPUT(url: activeURL, body: body, allowFallback: true)
    }

    private func sendPUT(url: URL, body: Data, allowFallback: Bool) {
        var req = URLRequest(url: url)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        session.dataTask(with: req) { [weak self] data, resp, _ in
            guard let self = self else { return }
            if let http = resp as? HTTPURLResponse, http.statusCode == 200 {
                let parsed = data.flatMap(parseLightState(from:))
                DispatchQueue.main.async {
                    self.activeURL = url
                    self.inFlightPut = false
                    if let s = parsed, self.pendingPatch.isEmpty {
                        self.onState?(s, url.host ?? "KeyLight")
                    }
                    self.flushPatch()
                }
                return
            }
            DispatchQueue.main.async {
                if allowFallback, let alt = self.discoveredURL, alt != url {
                    self.sendPUT(url: alt, body: body, allowFallback: false)
                } else {
                    self.inFlightPut = false
                    self.onOffline?()
                }
            }
        }.resume()
    }

    // ── NetServiceBrowserDelegate / NetServiceDelegate ──

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        service.delegate = self
        resolvingServices.append(service)
        service.resolve(withTimeout: 3.0)
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        guard let host = sender.hostName, sender.port > 0 else { return }
        let trimmed = host.hasSuffix(".") ? String(host.dropLast()) : host
        if let url = URL(string: "http://\(trimmed):\(sender.port)/elgato/lights") {
            DispatchQueue.main.async {
                self.discoveredURL = url
                if !self.hasConnected {
                    self.requestGET(url: url, allowFallback: false)
                }
            }
        }
    }
}

// ── SketchyBar sync helper ──────────────────────────────────────────────────

func setSketchybarColor(item: String?, color: String, wait: Bool = false) {
    guard let item = item, !item.isEmpty else { return }
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    var env = ProcessInfo.processInfo.environment
    let extra = "/opt/homebrew/bin:/usr/local/bin"
    env["PATH"] = extra + ":" + (env["PATH"] ?? "/usr/bin:/bin")
    task.environment = env
    task.arguments = ["sketchybar", "--set", item, "icon.color=\(color)"]
    task.standardOutput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    do {
        try task.run()
        if wait { task.waitUntilExit() }
    } catch {}
}

// ── Minimal dark floating window ────────────────────────────────────────────

final class KeyLightWindow: NSWindow {
    var onTogglePower: (() -> Void)?
    var onRefresh: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if event.keyCode == 53 { // Escape
            NSApp.terminate(nil)
            return
        }
        if flags.contains(.command), let chars = event.charactersIgnoringModifiers?.lowercased() {
            if chars == "q" || chars == "w" {
                NSApp.terminate(nil)
                return
            }
            if chars == "r" {
                onRefresh?()
                return
            }
        }
        if flags.isEmpty, event.keyCode == 49 { // Space
            onTogglePower?()
            return
        }
        super.keyDown(with: event)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let config: Config
    private let client: KeyLightClient
    private var window: KeyLightWindow!
    private var signalSources: [DispatchSourceSignal] = []

    private let powerButton = NSButton(title: "Off", target: nil, action: nil)
    private let statusLabel = NSTextField(labelWithString: "Connecting…")
    private let retryButton = NSButton(title: "Retry", target: nil, action: nil)
    private let tempSlider = NSSlider(value: 250, minValue: Double(kMinMired), maxValue: Double(kMaxMired), target: nil, action: nil)
    private let tempValue = NSTextField(labelWithString: "4000 K")
    private let brightSlider = NSSlider(value: 20, minValue: Double(kMinBrightness), maxValue: Double(kMaxBrightness), target: nil, action: nil)
    private let brightValue = NSTextField(labelWithString: "20%")

    private var lightOn = false
    private var hasSyncedOnce = false

    init(config: Config) {
        self.config = config
        self.client = KeyLightClient(primaryURL: config.primaryURL)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        installSignalHandlers()
        setSketchybarColor(item: config.sketchybarItem, color: "0xffff9500")
        buildWindow()
        positionOnBuiltinCenter()
        wireClient()

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        client.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        client.stop()
        setSketchybarColor(item: config.sketchybarItem, color: "0xff4e4e4e", wait: true)
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.terminate(nil)
    }

    private func installSignalHandlers() {
        for sig in [SIGINT, SIGTERM] {
            signal(sig, SIG_IGN)
            let src = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            src.setEventHandler { NSApp.terminate(nil) }
            src.resume()
            signalSources.append(src)
        }
    }

    private func buildWindow() {
        let size = NSSize(width: 360, height: 158)
        let win = KeyLightWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "KeyLight"
        win.appearance = NSAppearance(named: .darkAqua)
        win.isMovableByWindowBackground = true
        win.titlebarAppearsTransparent = true
        win.backgroundColor = NSColor(calibratedWhite: 0.13, alpha: 1.0)
        // Always on top on the built-in display's currently selected space only.
        win.level = .floating
        win.collectionBehavior = []
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.onTogglePower = { [weak self] in self?.togglePower() }
        win.onRefresh = { [weak self] in self?.retryConnect() }

        let root = NSView(frame: NSRect(origin: .zero, size: size))
        win.contentView = root

        powerButton.bezelStyle = .rounded
        powerButton.target = self
        powerButton.action = #selector(togglePower)
        powerButton.translatesAutoresizingMaskIntoConstraints = false

        statusLabel.font = .systemFont(ofSize: 12)
        statusLabel.textColor = .secondaryLabelColor
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        retryButton.bezelStyle = .rounded
        retryButton.controlSize = .small
        retryButton.target = self
        retryButton.action = #selector(retryConnect)
        retryButton.isHidden = true
        retryButton.translatesAutoresizingMaskIntoConstraints = false

        let statusStack = NSStackView(views: [statusLabel, retryButton])
        statusStack.orientation = .horizontal
        statusStack.alignment = .centerY
        statusStack.spacing = 8
        statusStack.translatesAutoresizingMaskIntoConstraints = false

        let tempLabel = makeRowLabel("Temp")
        tempSlider.isContinuous = true
        tempSlider.target = self
        tempSlider.action = #selector(tempChanged)
        tempSlider.translatesAutoresizingMaskIntoConstraints = false
        styleValueLabel(tempValue)

        let brightLabel = makeRowLabel("Bright")
        brightSlider.isContinuous = true
        brightSlider.target = self
        brightSlider.action = #selector(brightChanged)
        brightSlider.translatesAutoresizingMaskIntoConstraints = false
        styleValueLabel(brightValue)

        for v in [powerButton, statusStack, tempLabel, tempSlider, tempValue, brightLabel, brightSlider, brightValue] {
            root.addSubview(v)
        }

        NSLayoutConstraint.activate([
            powerButton.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            powerButton.topAnchor.constraint(equalTo: root.topAnchor, constant: 14),
            powerButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 84),

            statusStack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            statusStack.centerYAnchor.constraint(equalTo: powerButton.centerYAnchor),

            tempLabel.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            tempLabel.topAnchor.constraint(equalTo: powerButton.bottomAnchor, constant: 20),
            tempLabel.widthAnchor.constraint(equalToConstant: 46),

            tempSlider.leadingAnchor.constraint(equalTo: tempLabel.trailingAnchor, constant: 10),
            tempSlider.centerYAnchor.constraint(equalTo: tempLabel.centerYAnchor),

            tempValue.leadingAnchor.constraint(equalTo: tempSlider.trailingAnchor, constant: 10),
            tempValue.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            tempValue.centerYAnchor.constraint(equalTo: tempLabel.centerYAnchor),
            tempValue.widthAnchor.constraint(equalToConstant: 56),

            brightLabel.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 18),
            brightLabel.topAnchor.constraint(equalTo: tempLabel.bottomAnchor, constant: 18),
            brightLabel.widthAnchor.constraint(equalToConstant: 46),

            brightSlider.leadingAnchor.constraint(equalTo: brightLabel.trailingAnchor, constant: 10),
            brightSlider.centerYAnchor.constraint(equalTo: brightLabel.centerYAnchor),

            brightValue.leadingAnchor.constraint(equalTo: brightSlider.trailingAnchor, constant: 10),
            brightValue.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -18),
            brightValue.centerYAnchor.constraint(equalTo: brightLabel.centerYAnchor),
            brightValue.widthAnchor.constraint(equalToConstant: 56),
        ])

        setControlsEnabled(false)
        self.window = win
    }

    private func makeRowLabel(_ text: String) -> NSTextField {
        let lbl = NSTextField(labelWithString: text)
        lbl.font = .systemFont(ofSize: 13, weight: .medium)
        lbl.textColor = .labelColor
        lbl.translatesAutoresizingMaskIntoConstraints = false
        return lbl
    }

    private func styleValueLabel(_ lbl: NSTextField) {
        lbl.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        lbl.textColor = .secondaryLabelColor
        lbl.alignment = .right
        lbl.translatesAutoresizingMaskIntoConstraints = false
    }

    private func positionOnBuiltinCenter() {
        var chosen: NSScreen?
        var chosenBuiltin = false
        for screen in NSScreen.screens {
            if let num = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                let did = CGDirectDisplayID(num.uint32Value)
                if CGDisplayIsBuiltin(did) != 0 {
                    chosen = screen
                    chosenBuiltin = true
                    break
                }
            }
        }
        if chosen == nil {
            chosen = NSScreen.main ?? NSScreen.screens.first
        }
        guard let screen = chosen else { return }
        let origin = centeredOrigin(
            screenFrame: screen.frame,
            windowSize: window.frame.size,
            isBuiltin: chosenBuiltin,
            yOffset: config.yOffset
        )
        window.setFrameOrigin(origin)
    }

    private func wireClient() {
        client.onState = { [weak self] state, _ in
            guard let self = self else { return }
            self.hasSyncedOnce = true
            self.lightOn = state.on
            self.updatePowerUI()
            self.tempSlider.integerValue = state.temperature
            self.tempValue.stringValue = "\(miredToKelvin(state.temperature)) K"
            self.brightSlider.integerValue = state.brightness
            self.brightValue.stringValue = "\(state.brightness)%"
            self.statusLabel.stringValue = state.on ? "On" : "Off"
            self.statusLabel.textColor = state.on ? NSColor.systemOrange : .secondaryLabelColor
            self.retryButton.isHidden = true
            self.setControlsEnabled(true)
        }
        client.onOffline = { [weak self] in
            guard let self = self else { return }
            self.statusLabel.stringValue = "Offline"
            self.statusLabel.textColor = .systemRed
            self.retryButton.isHidden = false
            if !self.hasSyncedOnce {
                self.setControlsEnabled(false)
            }
        }
    }

    private func setControlsEnabled(_ enabled: Bool) {
        powerButton.isEnabled = enabled
        tempSlider.isEnabled = enabled
        brightSlider.isEnabled = enabled
    }

    private func updatePowerUI() {
        powerButton.title = lightOn ? "⏻  On" : "⏻  Off"
        powerButton.contentTintColor = lightOn ? .systemOrange : .secondaryLabelColor
    }

    @objc private func togglePower() {
        lightOn.toggle()
        updatePowerUI()
        statusLabel.stringValue = lightOn ? "On" : "Off"
        statusLabel.textColor = lightOn ? .systemOrange : .secondaryLabelColor
        client.sendPatch(["on": lightOn ? 1 : 0], immediate: true)
    }

    @objc private func tempChanged() {
        let mired = tempSlider.integerValue
        tempValue.stringValue = "\(miredToKelvin(mired)) K"
        let isRelease = NSApp.currentEvent?.type == .leftMouseUp
        client.sendPatch(["temperature": mired], immediate: isRelease)
    }

    @objc private func brightChanged() {
        let b = brightSlider.integerValue
        brightValue.stringValue = "\(b)%"
        let isRelease = NSApp.currentEvent?.type == .leftMouseUp
        client.sendPatch(["brightness": b], immediate: isRelease)
    }

    @objc private func retryConnect() {
        statusLabel.stringValue = "Connecting…"
        statusLabel.textColor = .secondaryLabelColor
        retryButton.isHidden = true
        client.fetchState()
    }
}

// ── Self-test (no UI, no network) ───────────────────────────────────────────

func runSelfTests() -> Int32 {
    var passed = 0
    func check(_ cond: Bool, _ name: String) {
        if cond {
            passed += 1
        } else {
            fputs("FAIL: \(name)\n", stderr)
            exit(1)
        }
    }

    check(miredToKelvin(143) == 7000, "143 mired -> 7000 K")
    check(miredToKelvin(344) == 2900, "344 mired -> 2900 K")
    check(miredToKelvin(200) == 5000, "200 mired -> 5000 K")
    check(miredToKelvin(100) == 7000, "clamps below min mired")
    check(miredToKelvin(500) == 2900, "clamps above max mired")

    let sample = #"{"numberOfLights":1,"lights":[{"on":1,"brightness":42,"temperature":344}]}"#.data(using: .utf8)!
    check(parseLightState(from: sample) == LightState(on: true, brightness: 42, temperature: 344), "parseLightState valid")
    check(parseLightState(from: Data("{}".utf8)) == nil, "parseLightState empty")

    // Built-in laptop screen 1800x1169 at (0,0), 360x158 window, yOffset 19:
    let p1 = centeredOrigin(screenFrame: CGRect(x: 0, y: 0, width: 1800, height: 1169),
                            windowSize: CGSize(width: 360, height: 158), isBuiltin: true, yOffset: 19)
    check(p1 == CGPoint(x: 720, y: 486), "builtin laptop centre: \(p1)")

    // Desk setup: built-in at x=2560, external at x=0 -> still centres on built-in:
    let p2 = centeredOrigin(screenFrame: CGRect(x: 2560, y: 0, width: 1800, height: 1169),
                            windowSize: CGSize(width: 360, height: 158), isBuiltin: true, yOffset: 19)
    check(p2 == CGPoint(x: 3280, y: 486), "builtin desk centre: \(p2)")

    // Clamshell / external display (isBuiltin=false -> no notch offset):
    let p3 = centeredOrigin(screenFrame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                            windowSize: CGSize(width: 360, height: 158), isBuiltin: false, yOffset: 19)
    check(p3 == CGPoint(x: 1100, y: 641), "external/clamshell centre: \(p3)")

    print("keylight_ui --self-test: \(passed)/\(passed) passed")
    return 0
}

// ── Entry point ─────────────────────────────────────────────────────────────

let cfg = parseArgs(CommandLine.arguments)
if cfg.selfTest {
    exit(runSelfTests())
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate(config: cfg)
app.delegate = delegate
app.run()

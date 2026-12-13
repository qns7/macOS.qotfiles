// ─────────────────────────────────────────────────────────────────────────────
// DeskLight — tiny native macOS control panel for an Elgato Key Light.
//
// Why a standalone AppKit helper instead of Elgato Control Center:
//   • opens centred on the built-in display (even when launched from an external
//     monitor at the desk), using the same 19 px notch/bar offset as lib/common.sh
//   • standard .regular AppKit window so yabai observes it natively
//     (focus_follows_mouse autoraise works in both directions; SketchyBar
//     front_app shows "DeskLight"; place_on_mouse_display skips it)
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
    var exportIconsetPath: String? = nil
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
        case "--export-iconset":
            if i + 1 < args.count {
                cfg.exportIconsetPath = args[i + 1]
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
let kMinKelvin = 2900
let kMaxKelvin = 7000
let kMinBrightness = 2
let kMaxBrightness = 100

func miredToKelvin(_ mired: Int) -> Int {
    let clamped = max(kMinMired, min(kMaxMired, mired))
    let raw = 1_000_000.0 / Double(clamped)
    return Int((raw / 50.0).rounded()) * 50
}

func kelvinToMired(_ kelvin: Int) -> Int {
    let clamped = max(kMinKelvin, min(kMaxKelvin, kelvin))
    let raw = (1_000_000.0 / Double(clamped)).rounded()
    return max(kMinMired, min(kMaxMired, Int(raw)))
}

func parseIntInput(_ text: String) -> Int? {
    let digits = text.trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: "K", with: "", options: .caseInsensitive)
        .replacingOccurrences(of: "%", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    return Int(digits)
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

    // Schedule on .common run-loop modes so live slider drags fire during
    // AppKit's .eventTracking loop instead of waiting until mouse-up.
    private func scheduleFlush(delay: TimeInterval = 0.05) {
        guard throttleTimer == nil else { return }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            self?.throttleTimer = nil
            self?.flushPatch()
        }
        RunLoop.main.add(timer, forMode: .common)
        throttleTimer = timer
    }

    func sendPatch(_ patch: [String: Any], immediate: Bool = false) {
        for (k, v) in patch { pendingPatch[k] = v }
        if immediate {
            throttleTimer?.invalidate()
            throttleTimer = nil
            flushPatch()
            return
        }
        if !inFlightPut && throttleTimer == nil {
            // Fire the first live drag update right away, then coalesce at 50 ms.
            flushPatch()
        } else {
            scheduleFlush(delay: 0.05)
        }
    }

    private func flushPatch() {
        guard !pendingPatch.isEmpty else { return }
        if inFlightPut {
            scheduleFlush(delay: 0.05)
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
                    self.hasConnected = true
                    self.inFlightPut = false
                    if let s = parsed, self.pendingPatch.isEmpty {
                        self.onState?(s, url.host ?? "KeyLight")
                    }
                    if !self.pendingPatch.isEmpty {
                        self.scheduleFlush(delay: 0.04)
                    }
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

// ── Desk lamp app icon renderer (runtime + build-time .iconset) ─────────────

func renderLampIcon(pixelSize: Int) -> NSImage {
    let s = CGFloat(pixelSize)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // macOS squircle-like rounded card with subtle warm glow
    let inset = s * 0.09
    let cardRect = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let radius = cardRect.width * 0.225
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: radius, yRadius: radius)

    let bgGrad = NSGradient(
        starting: NSColor(calibratedRed: 0.19, green: 0.19, blue: 0.21, alpha: 1.0),
        ending: NSColor(calibratedRed: 0.11, green: 0.11, blue: 0.13, alpha: 1.0)
    )
    bgGrad?.draw(in: cardPath, angle: -90)

    // Subtle warm amber glow inside the card
    NSGraphicsContext.saveGraphicsState()
    cardPath.addClip()
    let glow = NSGradient(
        starting: NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.12, alpha: 0.26),
        ending: NSColor(calibratedRed: 1.0, green: 0.58, blue: 0.0, alpha: 0.0)
    )
    glow?.draw(
        fromCenter: NSPoint(x: s * 0.50, y: s * 0.58),
        radius: 0,
        toCenter: NSPoint(x: s * 0.50, y: s * 0.52),
        radius: cardRect.width * 0.55,
        options: []
    )
    NSGraphicsContext.restoreGraphicsState()

    NSColor(calibratedWhite: 1.0, alpha: 0.14).setStroke()
    cardPath.lineWidth = max(1.0, s * 0.014)
    cardPath.stroke()

    // Crisp desk lamp SF Symbol in warm system orange
    let symCfg = NSImage.SymbolConfiguration(pointSize: s * 0.44, weight: .medium)
    if let raw = (NSImage(systemSymbolName: "lamp.desk.fill", accessibilityDescription: "DeskLight")
                  ?? NSImage(systemSymbolName: "lightbulb.fill", accessibilityDescription: "DeskLight"))?
        .withSymbolConfiguration(symCfg) {
        let tinted = NSImage(size: raw.size)
        tinted.lockFocus()
        raw.draw(in: NSRect(origin: .zero, size: raw.size))
        NSColor(calibratedRed: 1.0, green: 0.58, blue: 0.0, alpha: 1.0).set()
        NSRect(origin: .zero, size: raw.size).fill(using: .sourceAtop)
        tinted.unlockFocus()

        let scale = min((cardRect.width * 0.60) / raw.size.width, (cardRect.height * 0.60) / raw.size.height)
        let dw = raw.size.width * scale
        let dh = raw.size.height * scale
        tinted.draw(in: NSRect(x: (s - dw) / 2.0, y: (s - dh) / 2.0, width: dw, height: dh))
    }

    NSGraphicsContext.restoreGraphicsState()

    let img = NSImage(size: NSSize(width: s, height: s))
    img.addRepresentation(rep)
    return img
}

func exportIconset(to dirPath: String) -> Int32 {
    let fm = FileManager.default
    let dirURL = URL(fileURLWithPath: dirPath)
    do {
        try fm.createDirectory(at: dirURL, withIntermediateDirectories: true)
    } catch {
        fputs("Failed to create iconset dir: \(error)\n", stderr)
        return 1
    }
    let specs: [(String, Int)] = [
        ("icon_16x16.png", 16),
        ("icon_16x16@2x.png", 32),
        ("icon_32x32.png", 32),
        ("icon_32x32@2x.png", 64),
        ("icon_128x128.png", 128),
        ("icon_128x128@2x.png", 256),
        ("icon_256x256.png", 256),
        ("icon_256x256@2x.png", 512),
        ("icon_512x512.png", 512),
        ("icon_512x512@2x.png", 1024),
    ]
    for (filename, px) in specs {
        let img = renderLampIcon(pixelSize: px)
        guard let rep = img.representations.first as? NSBitmapImageRep,
              let png = rep.representation(using: .png, properties: [:]) else {
            fputs("Failed to encode \(filename)\n", stderr)
            return 1
        }
        do {
            try png.write(to: dirURL.appendingPathComponent(filename))
        } catch {
            fputs("Failed to write \(filename): \(error)\n", stderr)
            return 1
        }
    }
    return 0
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

// ── Custom UI controls ──────────────────────────────────────────────────────

// Square power button matching the exact height of the two stacked sliders.
final class PowerButton: NSControl {
    var isOn: Bool = false {
        didSet { needsDisplay = true }
    }
    private var isPressed: Bool = false {
        didSet { needsDisplay = true }
    }
    private let symbolImage: NSImage? = {
        let cfg = NSImage.SymbolConfiguration(pointSize: 24, weight: .medium)
        return NSImage(systemSymbolName: "power", accessibilityDescription: "Power")?
            .withSymbolConfiguration(cfg)
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not implemented") }

    override func draw(_ dirtyRect: NSRect) {
        let rect = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: rect, xRadius: 9, yRadius: 9)

        let bg: NSColor
        let border: NSColor
        let fg: NSColor
        if !isEnabled {
            bg = NSColor(calibratedWhite: 0.18, alpha: 0.6)
            border = NSColor(calibratedWhite: 0.28, alpha: 0.6)
            fg = NSColor(calibratedWhite: 0.42, alpha: 0.7)
        } else if isOn {
            bg = NSColor.systemOrange.withAlphaComponent(isPressed ? 0.28 : 0.18)
            border = NSColor.systemOrange.withAlphaComponent(0.85)
            fg = NSColor.systemOrange
        } else {
            bg = NSColor(calibratedWhite: isPressed ? 0.28 : 0.21, alpha: 1.0)
            border = NSColor(calibratedWhite: 0.34, alpha: 1.0)
            fg = NSColor.secondaryLabelColor
        }

        bg.setFill()
        path.fill()
        border.setStroke()
        path.lineWidth = 1.5
        path.stroke()

        if let img = symbolImage {
            let tinted = img.copy() as! NSImage
            tinted.lockFocus()
            fg.set()
            NSRect(origin: .zero, size: tinted.size).fill(using: .sourceAtop)
            tinted.unlockFocus()
            let drawRect = NSRect(
                x: (bounds.width - tinted.size.width) / 2.0,
                y: (bounds.height - tinted.size.height) / 2.0,
                width: tinted.size.width,
                height: tinted.size.height
            )
            tinted.draw(in: drawRect)
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard isEnabled else { return }
        isPressed = true
        while let next = window?.nextEvent(matching: [.leftMouseUp, .leftMouseDragged]) {
            let pt = convert(next.locationInWindow, from: nil)
            isPressed = bounds.contains(pt)
            if next.type == .leftMouseUp {
                let inside = bounds.contains(pt)
                isPressed = false
                if inside, let act = action {
                    NSApp.sendAction(act, to: target, from: self)
                }
                break
            }
        }
    }
}

// Slider with immediate zero-delay hover callback.
final class HoverSlider: NSSlider {
    var onHover: ((Bool) -> Void)?
    private var tracker: NSTrackingArea?

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracker { removeTrackingArea(t) }
        let t = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(t)
        tracker = t
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }
}

// Monospaced value label: instant hover hint + double-click to edit by hand.
final class EditableValueField: NSTextField, NSTextFieldDelegate {
    var displayText: String = "" {
        didSet {
            if !isEditing {
                stringValue = displayText
            }
        }
    }
    var editInitialText: (() -> String)?
    var onCommit: ((String) -> Void)?
    var onHover: ((Bool) -> Void)?
    var onEditingChanged: ((Bool) -> Void)?
    private(set) var isEditing = false
    private var cancelled = false
    private var tracker: NSTrackingArea?

    init(initial: String) {
        self.displayText = initial
        super.init(frame: .zero)
        stringValue = initial
        font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        textColor = .secondaryLabelColor
        alignment = .right
        isBordered = false
        isBezeled = false
        drawsBackground = false
        isEditable = false
        isSelectable = false
        focusRingType = .exterior
        delegate = self
        translatesAutoresizingMaskIntoConstraints = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not implemented") }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracker { removeTrackingArea(t) }
        let t = NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(t)
        tracker = t
    }

    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 && isEnabled && !isEditing {
            beginEditing()
        } else {
            super.mouseDown(with: event)
        }
    }

    func beginEditing() {
        isEditing = true
        cancelled = false
        isEditable = true
        isSelectable = true
        isBezeled = true
        bezelStyle = .roundedBezel
        drawsBackground = true
        textColor = .labelColor
        stringValue = editInitialText?() ?? displayText
        onEditingChanged?(true)
        window?.makeFirstResponder(self)
        currentEditor()?.selectAll(nil)
    }

    private func finishEditing(commit: Bool) {
        guard isEditing else { return }
        let raw = stringValue
        isEditing = false
        isEditable = false
        isSelectable = false
        isBezeled = false
        drawsBackground = false
        textColor = .secondaryLabelColor
        onEditingChanged?(false)
        window?.makeFirstResponder(window)
        if commit {
            onCommit?(raw)
        }
        stringValue = displayText
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            cancelled = true
            finishEditing(commit: false)
            return true
        }
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            finishEditing(commit: true)
            return true
        }
        return false
    }

    func controlTextDidEndEditing(_ obj: Notification) {
        if isEditing {
            finishEditing(commit: !cancelled)
        }
    }
}

// ── Minimal dark floating window ────────────────────────────────────────────

final class KeyLightWindow: NSWindow {
    var onTogglePower: (() -> Void)?
    var onRefresh: (() -> Void)?
    var onCenterWindow: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func sendEvent(_ event: NSEvent) {
        // Double-clicking the titlebar (outside the close button) snaps back to built-in centre.
        if event.type == .leftMouseDown, event.clickCount == 2 {
            let pt = event.locationInWindow
            if pt.y >= contentLayoutRect.maxY && pt.x > 36 {
                onCenterWindow?()
                return
            }
        }
        super.sendEvent(event)
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let editingText = firstResponder is NSTextView

        if flags.contains(.command), let chars = event.charactersIgnoringModifiers?.lowercased() {
            if chars == "q" || chars == "w" {
                NSApp.terminate(nil)
                return
            }
            if chars == "r" && !editingText {
                onRefresh?()
                return
            }
        }
        if !editingText {
            if event.keyCode == 53 { // Escape
                NSApp.terminate(nil)
                return
            }
            if flags.isEmpty && event.keyCode == 49 { // Space
                onTogglePower?()
                return
            }
        }
        super.keyDown(with: event)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private let config: Config
    private let client: KeyLightClient
    private var window: KeyLightWindow!
    private var signalSources: [DispatchSourceSignal] = []

    private let powerButton = PowerButton()
    private let retryButton = NSButton(title: "Retry", target: nil, action: nil)
    private let titlebarHintLabel = NSTextField(labelWithString: "")
    private let tempSlider = HoverSlider(value: 250, minValue: Double(kMinMired), maxValue: Double(kMaxMired), target: nil, action: nil)
    private let tempValue = EditableValueField(initial: "4000 K")
    private let brightSlider = HoverSlider(value: 20, minValue: Double(kMinBrightness), maxValue: Double(kMaxBrightness), target: nil, action: nil)
    private let brightValue = EditableValueField(initial: "20%")

    private var lightOn = false
    private var hasSyncedOnce = false
    private var draggingTemp = false
    private var draggingBright = false
    private var hoverHint: String? = nil

    init(config: Config) {
        self.config = config
        self.client = KeyLightClient(primaryURL: config.primaryURL)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        installSignalHandlers()
        NSApp.applicationIconImage = renderLampIcon(pixelSize: 512)
        setSketchybarColor(item: config.sketchybarItem, color: "0xffff9500")
        buildWindow()
        window.layoutIfNeeded()
        // Lock vertical content height to the final Auto Layout height while keeping
        // width adjustable so yabai keeps can-resize=true / is-floating=false.
        let h = window.contentLayoutRect.height
        window.contentMinSize = NSSize(width: 320, height: h)
        window.contentMaxSize = NSSize(width: 520, height: h)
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

    private func refreshHint() {
        if tempValue.isEditing {
            titlebarHintLabel.stringValue = "2900–7000 K"
        } else if brightValue.isEditing {
            titlebarHintLabel.stringValue = "2–100% (0–1=Off)"
        } else {
            titlebarHintLabel.stringValue = hoverHint ?? ""
        }
    }

    private func buildWindow() {
        let size = NSSize(width: 356, height: 78)
        let win = KeyLightWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        // Allow horizontal resizing (320..520) while locking vertical height so
        // AXSize stays settable -> yabai sees can-resize=true, is-floating=false,
        // enabling focus_follows_mouse autoraise when moving off DeskLight.
        win.contentMinSize = NSSize(width: 320, height: size.height)
        win.contentMaxSize = NSSize(width: 520, height: size.height)
        win.title = "DeskLight"
        win.appearance = NSAppearance(named: .darkAqua)
        win.isMovableByWindowBackground = false
        win.titlebarAppearsTransparent = true
        win.backgroundColor = NSColor(calibratedWhite: 0.13, alpha: 1.0)
        // Normal window level on the built-in display's current space only.
        // Disable the green zoom/fullscreen button (greyed out, no fullscreen)
        // while keeping .resizable so yabai sees can-resize=true / is-floating=false.
        win.level = .normal
        win.collectionBehavior = [.fullScreenNone]
        win.standardWindowButton(.zoomButton)?.isEnabled = false
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.onTogglePower = { [weak self] in self?.togglePower() }
        win.onRefresh = { [weak self] in self?.retryConnect() }
        win.onCenterWindow = { [weak self] in self?.positionOnBuiltinCenter() }

        // Right-aligned info text in the topbar (keeps "DeskLight" title in place).
        titlebarHintLabel.stringValue = "Connecting…"
        titlebarHintLabel.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        titlebarHintLabel.textColor = .secondaryLabelColor
        titlebarHintLabel.alignment = .right
        titlebarHintLabel.lineBreakMode = .byTruncatingTail
        titlebarHintLabel.translatesAutoresizingMaskIntoConstraints = false

        let accessoryView = NSView(frame: NSRect(x: 0, y: 0, width: 118, height: 22))
        accessoryView.addSubview(titlebarHintLabel)
        NSLayoutConstraint.activate([
            titlebarHintLabel.leadingAnchor.constraint(equalTo: accessoryView.leadingAnchor, constant: 4),
            titlebarHintLabel.trailingAnchor.constraint(equalTo: accessoryView.trailingAnchor, constant: -10),
            titlebarHintLabel.centerYAnchor.constraint(equalTo: accessoryView.centerYAnchor),
        ])
        let accessoryVC = NSTitlebarAccessoryViewController()
        accessoryVC.view = accessoryView
        accessoryVC.layoutAttribute = .right
        win.addTitlebarAccessoryViewController(accessoryVC)

        let root = NSView(frame: NSRect(origin: .zero, size: size))
        win.contentView = root

        powerButton.target = self
        powerButton.action = #selector(togglePower)
        powerButton.translatesAutoresizingMaskIntoConstraints = false

        retryButton.bezelStyle = .rounded
        retryButton.controlSize = .small
        retryButton.target = self
        retryButton.action = #selector(retryConnect)
        retryButton.isHidden = true
        retryButton.translatesAutoresizingMaskIntoConstraints = false

        let tempHint = "2900–7000 K"
        let brightHint = "2–100% (0–1=Off)"

        tempSlider.isContinuous = true
        tempSlider.target = self
        tempSlider.action = #selector(tempChanged)
        tempSlider.translatesAutoresizingMaskIntoConstraints = false
        tempSlider.onHover = { [weak self] inside in
            self?.hoverHint = inside ? tempHint : nil
            self?.refreshHint()
        }

        tempValue.onHover = { [weak self] inside in
            self?.hoverHint = inside ? tempHint : nil
            self?.refreshHint()
        }
        tempValue.onEditingChanged = { [weak self] _ in self?.refreshHint() }
        tempValue.editInitialText = { [weak self] in
            guard let self = self else { return "" }
            return "\(miredToKelvin(self.tempSlider.integerValue))"
        }
        tempValue.onCommit = { [weak self] raw in
            guard let self = self, let kelvin = parseIntInput(raw) else { return }
            let mired = kelvinToMired(kelvin)
            self.tempSlider.integerValue = mired
            self.tempValue.displayText = "\(miredToKelvin(mired)) K"
            self.client.sendPatch(["temperature": mired], immediate: true)
        }

        brightSlider.isContinuous = true
        brightSlider.target = self
        brightSlider.action = #selector(brightChanged)
        brightSlider.translatesAutoresizingMaskIntoConstraints = false
        brightSlider.onHover = { [weak self] inside in
            self?.hoverHint = inside ? brightHint : nil
            self?.refreshHint()
        }

        brightValue.onHover = { [weak self] inside in
            self?.hoverHint = inside ? brightHint : nil
            self?.refreshHint()
        }
        brightValue.onEditingChanged = { [weak self] _ in self?.refreshHint() }
        brightValue.editInitialText = { [weak self] in
            guard let self = self else { return "" }
            return "\(self.brightSlider.integerValue)"
        }
        brightValue.onCommit = { [weak self] raw in
            guard let self = self, let val = parseIntInput(raw) else { return }
            if val <= 1 {
                self.lightOn = false
                self.powerButton.isOn = false
                self.client.sendPatch(["on": 0], immediate: true)
                return
            }
            let clamped = max(kMinBrightness, min(kMaxBrightness, val))
            self.brightSlider.integerValue = clamped
            self.brightValue.displayText = "\(clamped)%"
            self.client.sendPatch(["brightness": clamped], immediate: true)
        }

        for v in [powerButton, retryButton, tempSlider, tempValue, brightSlider, brightValue] {
            root.addSubview(v)
        }

        NSLayoutConstraint.activate([
            // Tightly stacked sliders on the right
            tempSlider.topAnchor.constraint(equalTo: root.topAnchor, constant: 12),
            tempSlider.leadingAnchor.constraint(equalTo: powerButton.trailingAnchor, constant: 14),

            tempValue.leadingAnchor.constraint(equalTo: tempSlider.trailingAnchor, constant: 10),
            tempValue.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            tempValue.centerYAnchor.constraint(equalTo: tempSlider.centerYAnchor),
            tempValue.widthAnchor.constraint(equalToConstant: 56),

            brightSlider.topAnchor.constraint(equalTo: tempSlider.bottomAnchor, constant: 12),
            brightSlider.leadingAnchor.constraint(equalTo: tempSlider.leadingAnchor),
            brightSlider.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -14),

            brightValue.leadingAnchor.constraint(equalTo: brightSlider.trailingAnchor, constant: 10),
            brightValue.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -16),
            brightValue.centerYAnchor.constraint(equalTo: brightSlider.centerYAnchor),
            brightValue.widthAnchor.constraint(equalToConstant: 56),

            // Power button matches the exact vertical span of the two stacked sliders
            powerButton.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 16),
            powerButton.topAnchor.constraint(equalTo: tempSlider.topAnchor),
            powerButton.bottomAnchor.constraint(equalTo: brightSlider.bottomAnchor),
            powerButton.widthAnchor.constraint(equalTo: powerButton.heightAnchor),

            // Retry button shown only when offline
            retryButton.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -14),
            retryButton.topAnchor.constraint(equalTo: root.topAnchor, constant: 2),
        ])

        setControlsEnabled(false)
        self.window = win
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
            self.powerButton.isOn = state.on
            if !self.draggingTemp && !self.tempValue.isEditing {
                self.tempSlider.integerValue = state.temperature
                self.tempValue.displayText = "\(miredToKelvin(state.temperature)) K"
            }
            if !self.draggingBright && !self.brightValue.isEditing {
                self.brightSlider.integerValue = state.brightness
                self.brightValue.displayText = "\(state.brightness)%"
            }
            self.window.title = "DeskLight"
            self.refreshHint()
            self.retryButton.isHidden = true
            self.setControlsEnabled(true)
        }
        client.onOffline = { [weak self] in
            guard let self = self else { return }
            self.window.title = "DeskLight"
            self.titlebarHintLabel.stringValue = "Offline"
            self.retryButton.isHidden = false
            if !self.hasSyncedOnce {
                self.setControlsEnabled(false)
            }
        }
    }

    private func setControlsEnabled(_ enabled: Bool) {
        powerButton.isEnabled = enabled
        tempSlider.isEnabled = enabled
        tempValue.isEnabled = enabled
        brightSlider.isEnabled = enabled
        brightValue.isEnabled = enabled
    }

    @objc private func togglePower() {
        lightOn.toggle()
        powerButton.isOn = lightOn
        client.sendPatch(["on": lightOn ? 1 : 0], immediate: true)
    }

    @objc private func tempChanged() {
        let mired = tempSlider.integerValue
        tempValue.displayText = "\(miredToKelvin(mired)) K"
        let evType = NSApp.currentEvent?.type
        let isRelease = (evType == .leftMouseUp)
        draggingTemp = (evType == .leftMouseDragged || evType == .leftMouseDown)
        client.sendPatch(["temperature": mired], immediate: isRelease)
    }

    @objc private func brightChanged() {
        let b = brightSlider.integerValue
        brightValue.displayText = "\(b)%"
        let evType = NSApp.currentEvent?.type
        let isRelease = (evType == .leftMouseUp)
        draggingBright = (evType == .leftMouseDragged || evType == .leftMouseDown)
        client.sendPatch(["brightness": b], immediate: isRelease)
    }

    @objc private func retryConnect() {
        titlebarHintLabel.stringValue = "Connecting…"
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

    check(kelvinToMired(7000) == 143, "7000 K -> 143 mired")
    check(kelvinToMired(2900) == 344, "2900 K -> 344 mired")
    check(kelvinToMired(5000) == 200, "5000 K -> 200 mired")
    check(kelvinToMired(1000) == 344, "clamps low K -> 344")
    check(kelvinToMired(9999) == 143, "clamps high K -> 143")

    check(parseIntInput("4500 K") == 4500, "parseIntInput '4500 K'")
    check(parseIntInput(" 65% ") == 65, "parseIntInput ' 65% '")
    check(parseIntInput("abc") == nil, "parseIntInput invalid")

    let sample = #"{"numberOfLights":1,"lights":[{"on":1,"brightness":42,"temperature":344}]}"#.data(using: .utf8)!
    check(parseLightState(from: sample) == LightState(on: true, brightness: 42, temperature: 344), "parseLightState valid")
    check(parseLightState(from: Data("{}".utf8)) == nil, "parseLightState empty")

    // Built-in laptop screen 1800x1169 at (0,0), 344x106 window, yOffset 19:
    let p1 = centeredOrigin(screenFrame: CGRect(x: 0, y: 0, width: 1800, height: 1169),
                            windowSize: CGSize(width: 344, height: 106), isBuiltin: true, yOffset: 19)
    check(p1 == CGPoint(x: 728, y: 512), "builtin laptop centre: \(p1)")

    // Desk setup: built-in at x=2560, external at x=0 -> still centres on built-in:
    let p2 = centeredOrigin(screenFrame: CGRect(x: 2560, y: 0, width: 1800, height: 1169),
                            windowSize: CGSize(width: 344, height: 106), isBuiltin: true, yOffset: 19)
    check(p2 == CGPoint(x: 3288, y: 512), "builtin desk centre: \(p2)")

    // Clamshell / external display (isBuiltin=false -> no notch offset):
    let p3 = centeredOrigin(screenFrame: CGRect(x: 0, y: 0, width: 2560, height: 1440),
                            windowSize: CGSize(width: 344, height: 106), isBuiltin: false, yOffset: 19)
    check(p3 == CGPoint(x: 1108, y: 667), "external/clamshell centre: \(p3)")

    print("DeskLight --self-test: \(passed)/\(passed) passed")
    return 0
}

// ── Entry point ─────────────────────────────────────────────────────────────

let cfg = parseArgs(CommandLine.arguments)
if cfg.selfTest {
    exit(runSelfTests())
}
if let iconsetDir = cfg.exportIconsetPath {
    exit(exportIconset(to: iconsetDir))
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate(config: cfg)
app.delegate = delegate
app.run()

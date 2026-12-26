// ─────────────────────────────────────────────────────────────────────────────
// ai_panel — floating non-activating dropdown panel for the C:1:2:3:G AI monitor.
//
// Why a standalone AppKit NSPanel instead of a SketchyBar popup:
//   SketchyBar only renders popups on the currently focused display
//   (bar->adid == active_adid in src/bar.c). With the bar pinned to the
//   built-in display, pressing ctrl + shift + cmd - a from an external screen
//   left SketchyBar's popup parked off-screen at (-9999, -9999).
//
//   A borderless .nonactivatingPanel at .popUpMenu level places itself directly
//   under C:1:2:3:G on the built-in display using global coordinates — regardless
//   of which display holds focus or where the pointer is — without stealing
//   focus, moving the mouse, running a background daemon, or needing
//   Accessibility permission.
//
// Protocol:
//   ai_panel <data.json> <pidfile>
//   • Reads the layout & rows rendered by ~/bin/ai_usage from <data.json>.
//   • Writes its PID to <pidfile> while open and removes it on exit.
//   • SIGUSR1 reloads <data.json> and resizes in place (top edge pinned).
//   • SIGTERM / SIGINT / clicking outside / clicking a closing row exits.
//
// Built by:   install.sh (swiftc -O, signed com.q.ai_panel)
// Linked as:  ~/bin/ai_panel
// ─────────────────────────────────────────────────────────────────────────────
import AppKit
import Foundation

// ── JSON schema (produced by ~/bin/ai_usage) ────────────────────────────────

struct AnchorInfo: Decodable {
    let x: Double
    let y: Double
    let bar_left: Double?
    let bar_right: Double?
    let bar_top: Double?
    let bar_bottom: Double?
}

struct PanelRow: Decodable {
    let kind: String
    let height: Double
    let icon: String?
    let icon_color: String?
    let text: String?
    let left: String?
    let right: String?
    let color: String?
    let action: String?
    let closes: Bool?
}

struct PanelPayload: Decodable {
    let anchor: AnchorInfo?
    let click_bin: String?
    let rows: [PanelRow]
}

// ── Helpers: colours & fonts ────────────────────────────────────────────────

func parseHexColor(_ raw: String?, fallback: NSColor = .white) -> NSColor {
    guard var s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else {
        return fallback
    }
    if s.hasPrefix("0x") || s.hasPrefix("0X") {
        s.removeFirst(2)
    } else if s.hasPrefix("#") {
        s.removeFirst(1)
    }
    guard let val = UInt64(s, radix: 16) else { return fallback }
    if s.count == 8 {
        let a = CGFloat((val >> 24) & 0xff) / 255.0
        let r = CGFloat((val >> 16) & 0xff) / 255.0
        let g = CGFloat((val >> 8) & 0xff) / 255.0
        let b = CGFloat(val & 0xff) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    } else if s.count == 6 {
        let r = CGFloat((val >> 16) & 0xff) / 255.0
        let g = CGFloat((val >> 8) & 0xff) / 255.0
        let b = CGFloat(val & 0xff) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }
    return fallback
}

func loadFont(family: String, face: String, size: CGFloat, fallbackWeight: NSFont.Weight = .regular) -> NSFont {
    let desc = NSFontDescriptor(fontAttributes: [
        .family: family,
        .face: face,
    ])
    if let font = NSFont(descriptor: desc, size: size) {
        return font
    }
    if let font = NSFont(name: "\(family.replacingOccurrences(of: " ", with: ""))-\(face)", size: size) {
        return font
    }
    return NSFont.monospacedSystemFont(ofSize: size, weight: fallbackWeight)
}

struct RowStyle {
    let textFont: NSFont
    let iconFont: NSFont
    let textX: CGFloat
    let iconX: CGFloat
    let iconWidth: CGFloat
    let yNudge: CGFloat
}

struct FontSet {
    let chivoRegular16 = loadFont(family: "Chivo Mono", face: "Regular", size: 16.0, fallbackWeight: .regular)
    let chivoMedium16  = loadFont(family: "Chivo Mono", face: "Medium",  size: 16.0, fallbackWeight: .medium)
    let chivoRegular145 = loadFont(family: "Chivo Mono", face: "Regular", size: 14.5, fallbackWeight: .regular)
    let chivoRegular135 = loadFont(family: "Chivo Mono", face: "Regular", size: 13.5, fallbackWeight: .regular)
    let sfMonoMed13    = loadFont(family: "SF Mono",    face: "Medium",  size: 13.0, fallbackWeight: .medium)
    let sfMonoMed12    = loadFont(family: "SF Mono",    face: "Medium",  size: 12.0, fallbackWeight: .medium)
    let sfProMed15     = loadFont(family: "SF Pro Text", face: "Medium", size: 15.0, fallbackWeight: .medium)

    func style(for kind: String) -> RowStyle {
        switch kind {
        case "header":
            return RowStyle(textFont: chivoMedium16, iconFont: sfMonoMed13, textX: 31, iconX: 12, iconWidth: 14, yNudge: 0)
        case "agent":
            return RowStyle(textFont: chivoRegular16, iconFont: sfMonoMed13, textX: 31, iconX: 11, iconWidth: 14, yNudge: 0)
        case "meta":
            return RowStyle(textFont: chivoRegular135, iconFont: sfMonoMed13, textX: 31, iconX: 12, iconWidth: 14, yNudge: -2)
        case "storage_hdr":
            return RowStyle(textFont: chivoMedium16, iconFont: sfMonoMed13, textX: 31, iconX: 11, iconWidth: 14, yNudge: 0)
        case "proj":
            return RowStyle(textFont: chivoRegular145, iconFont: sfMonoMed13, textX: 31, iconX: 12, iconWidth: 14, yNudge: 0)
        case "proj_more":
            return RowStyle(textFont: chivoRegular135, iconFont: sfMonoMed13, textX: 31, iconX: 12, iconWidth: 14, yNudge: 0)
        case "caches_hdr":
            return RowStyle(textFont: chivoRegular145, iconFont: sfMonoMed12, textX: 48, iconX: 31, iconWidth: 12, yNudge: 0)
        case "cache":
            return RowStyle(textFont: chivoRegular145, iconFont: sfMonoMed12, textX: 48, iconX: 31, iconWidth: 12, yNudge: 0)
        case "footer":
            return RowStyle(textFont: chivoRegular135, iconFont: sfProMed15, textX: 31, iconX: 10, iconWidth: 16, yNudge: 0)
        default:
            return RowStyle(textFont: chivoRegular145, iconFont: sfMonoMed13, textX: 31, iconX: 12, iconWidth: 14, yNudge: 0)
        }
    }
}

let rightMargin: CGFloat = 16
let dividerInset: CGFloat = 12
let hoverInsetX: CGFloat = 6

func measureText(_ text: String, font: NSFont) -> CGFloat {
    let attrs: [NSAttributedString.Key: Any] = [.font: font]
    return ceil((text as NSString).size(withAttributes: attrs).width)
}

func computePanelSize(rows: [PanelRow], fonts: FontSet) -> CGSize {
    var maxWidth: CGFloat = 460
    var totalHeight: CGFloat = 0

    for row in rows {
        totalHeight += CGFloat(row.height)
        if row.kind == "spacer" || row.kind == "divider" { continue }
        let st = fonts.style(for: row.kind)
        if let text = row.text, !text.isEmpty {
            let w = st.textX + measureText(text, font: st.textFont) + rightMargin
            if w > maxWidth { maxWidth = w }
        } else if let left = row.left {
            // Cap left column contribution so long project names truncate cleanly
            // instead of stretching the panel wider than the quota table.
            let lw = min(measureText(left, font: st.textFont), 280)
            let rw = measureText(row.right ?? "", font: st.textFont)
            let w = st.textX + lw + 24 + rw + rightMargin
            if w > maxWidth { maxWidth = w }
        }
    }

    return CGSize(width: ceil(maxWidth), height: ceil(totalHeight))
}

// ── Custom flipped content view & clickable rows ────────────────────────────

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class RowView: NSView {
    let row: PanelRow
    let style: RowStyle
    let onClick: ((PanelRow) -> Void)?
    private var hovered = false
    private var pressed = false
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    init(frame: NSRect, row: PanelRow, style: RowStyle, onClick: ((PanelRow) -> Void)?) {
        self.row = row
        self.style = style
        self.onClick = onClick
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if row.action != nil {
            addCursorRect(bounds, cursor: .pointingHand)
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let t = tracking { removeTrackingArea(t) }
        guard row.action != nil else { return }
        let t = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(t)
        tracking = t
    }

    override func mouseEntered(with event: NSEvent) {
        guard row.action != nil else { return }
        hovered = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        guard hovered else { return }
        hovered = false
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        guard row.action != nil else { return }
        pressed = true
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        guard row.action != nil else { return }
        let wasPressed = pressed
        pressed = false
        needsDisplay = true
        guard wasPressed else { return }
        let pt = convert(event.locationInWindow, from: nil)
        if bounds.contains(pt) {
            onClick?(row)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        if row.kind == "divider" {
            parseHexColor("0xff2e2e2e").setFill()
            NSRect(x: dividerInset, y: 0, width: max(1, bounds.width - dividerInset * 2), height: 1).fill()
            return
        }
        if row.kind == "spacer" { return }

        if (hovered || pressed) && row.action != nil {
            NSColor(white: 1.0, alpha: pressed ? 0.13 : 0.075).setFill()
            let pill = NSRect(x: hoverInsetX, y: 1, width: bounds.width - hoverInsetX * 2, height: max(1, bounds.height - 2))
            NSBezierPath(roundedRect: pill, xRadius: 6, yRadius: 6).fill()
        }

        if let icon = row.icon, !icon.isEmpty {
            let p = NSMutableParagraphStyle()
            p.alignment = .center
            let attrs: [NSAttributedString.Key: Any] = [
                .font: style.iconFont,
                .foregroundColor: parseHexColor(row.icon_color),
                .paragraphStyle: p,
            ]
            let sz = (icon as NSString).size(withAttributes: attrs)
            let y = floor((bounds.height - sz.height) / 2.0) + style.yNudge
            let rect = NSRect(x: style.iconX, y: y, width: style.iconWidth, height: ceil(sz.height))
            (icon as NSString).draw(in: rect, withAttributes: attrs)
        }

        let textColor = parseHexColor(row.color, fallback: parseHexColor("0xffc7c7c7"))

        if let left = row.left {
            let rightStr = row.right ?? ""
            let rightAttrs: [NSAttributedString.Key: Any] = [
                .font: style.textFont,
                .foregroundColor: textColor,
            ]
            let rsz = (rightStr as NSString).size(withAttributes: rightAttrs)
            let ry = floor((bounds.height - rsz.height) / 2.0) + style.yNudge
            let rx = bounds.width - rightMargin - ceil(rsz.width)
            if !rightStr.isEmpty {
                (rightStr as NSString).draw(
                    in: NSRect(x: rx, y: ry, width: ceil(rsz.width) + 2, height: ceil(rsz.height)),
                    withAttributes: rightAttrs
                )
            }

            let lp = NSMutableParagraphStyle()
            lp.lineBreakMode = .byTruncatingTail
            let leftAttrs: [NSAttributedString.Key: Any] = [
                .font: style.textFont,
                .foregroundColor: textColor,
                .paragraphStyle: lp,
            ]
            let lsz = (left as NSString).size(withAttributes: leftAttrs)
            let ly = floor((bounds.height - lsz.height) / 2.0) + style.yNudge
            let maxLeftW = max(20, rx - style.textX - 12)
            (left as NSString).draw(
                in: NSRect(x: style.textX, y: ly, width: maxLeftW, height: ceil(lsz.height)),
                withAttributes: leftAttrs
            )
        } else if let text = row.text, !text.isEmpty {
            let p = NSMutableParagraphStyle()
            p.lineBreakMode = .byTruncatingTail
            let attrs: [NSAttributedString.Key: Any] = [
                .font: style.textFont,
                .foregroundColor: textColor,
                .paragraphStyle: p,
            ]
            let sz = (text as NSString).size(withAttributes: attrs)
            let y = floor((bounds.height - sz.height) / 2.0) + style.yNudge
            let availW = max(20, bounds.width - style.textX - rightMargin + 2)
            (text as NSString).draw(
                in: NSRect(x: style.textX, y: y, width: availW, height: ceil(sz.height)),
                withAttributes: attrs
            )
        }
    }
}

// ── Floating non-activating panel controller ────────────────────────────────

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class PanelController: NSObject, NSApplicationDelegate {
    let dataPath: String
    let pidPath: String
    let fonts = FontSet()

    var panel: FloatingPanel!
    var effectView: NSVisualEffectView!
    var tintView: NSView!
    var rowsHost: FlippedView!

    var currentPayload: PanelPayload?
    var barRectAppKit: NSRect?
    var globalMouseMonitor: Any?
    var sigUsr1: DispatchSourceSignal?
    var sigTerm: DispatchSourceSignal?
    var sigInt: DispatchSourceSignal?
    var isClosing = false

    init(dataPath: String, pidPath: String) {
        self.dataPath = dataPath
        self.pidPath = pidPath
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        writePidFile()
        setupPanel()
        setupSignals()
        reloadPayload()
        setupDismissMonitor()
        panel.orderFrontRegardless()
    }

    func setupPanel() {
        let initial = NSRect(x: 0, y: 0, width: 480, height: 200)
        panel = FloatingPanel(
            contentRect: initial,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true
        panel.isMovable = false

        effectView = NSVisualEffectView(frame: initial)
        effectView.material = .hudWindow
        effectView.blendingMode = .behindWindow
        effectView.state = .active
        effectView.appearance = NSAppearance(named: .darkAqua)
        effectView.wantsLayer = true
        effectView.layer?.cornerRadius = 12
        effectView.layer?.masksToBounds = true
        effectView.layer?.borderWidth = 1
        effectView.layer?.borderColor = parseHexColor("0xff3a3a3a").cgColor
        effectView.autoresizingMask = [.width, .height]

        tintView = NSView(frame: initial)
        tintView.wantsLayer = true
        tintView.layer?.backgroundColor = NSColor(srgbRed: 17/255, green: 17/255, blue: 17/255, alpha: 0.84).cgColor
        tintView.autoresizingMask = [.width, .height]
        effectView.addSubview(tintView)

        rowsHost = FlippedView(frame: initial)
        rowsHost.autoresizingMask = [.width, .height]
        effectView.addSubview(rowsHost)

        panel.contentView = effectView
    }

    func setupSignals() {
        signal(SIGUSR1, SIG_IGN)
        signal(SIGTERM, SIG_IGN)
        signal(SIGINT, SIG_IGN)

        let usr1 = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        usr1.setEventHandler { [weak self] in self?.reloadPayload() }
        usr1.resume()
        sigUsr1 = usr1

        let term = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        term.setEventHandler { [weak self] in self?.shutdown() }
        term.resume()
        sigTerm = term

        let intr = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        intr.setEventHandler { [weak self] in self?.shutdown() }
        intr.resume()
        sigInt = intr
    }

    func setupDismissMonitor() {
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self = self, !self.isClosing else { return }
            let pt = NSEvent.mouseLocation
            if self.panel.frame.contains(pt) {
                return
            }
            // If left-clicking directly on C:1:2:3:G in the bar, let click_ai.sh toggle
            // send SIGTERM instead of racing (close + immediate re-open).
            if event.type == .leftMouseDown, let barRect = self.barRectAppKit, barRect.contains(pt) {
                return
            }
            self.shutdown()
        }
    }

    func primaryScreenHeight() -> CGFloat {
        // NSScreen.screens[0] is always the primary display whose top-left is (0, 0) in CG coords.
        NSScreen.screens.first?.frame.height ?? 1080
    }

    func computeFrame(size: CGSize, anchor: AnchorInfo?) -> NSRect {
        let h0 = primaryScreenHeight()

        if let a = anchor {
            let anchorX = CGFloat(a.x)
            let appkitTopY = h0 - CGFloat(a.y)

            if let bl = a.bar_left, let br = a.bar_right, let bt = a.bar_top, let bb = a.bar_bottom {
                barRectAppKit = NSRect(
                    x: CGFloat(bl),
                    y: h0 - CGFloat(bb),
                    width: CGFloat(br - bl),
                    height: CGFloat(bb - bt)
                )
            } else {
                barRectAppKit = nil
            }

            // Pick the screen that owns the anchor point (falls back to nearest horizontally).
            let probe = NSPoint(x: anchorX, y: appkitTopY - 1)
            let screen = NSScreen.screens.first(where: { $0.frame.contains(probe) })
                ?? NSScreen.screens.min(by: { abs($0.frame.midX - anchorX) < abs($1.frame.midX - anchorX) })
                ?? NSScreen.main

            var x = round(anchorX - size.width / 2.0)
            var y = round(appkitTopY - size.height)
            if let sf = screen?.frame {
                let minX = sf.minX + 8
                let maxX = sf.maxX - size.width - 8
                if maxX >= minX {
                    x = min(max(x, minX), maxX)
                }
                let minY = sf.minY + 8
                if y < minY { y = minY }
            }
            return NSRect(x: x, y: y, width: size.width, height: size.height)
        }

        // Fallback if SketchyBar wasn't reachable: top-right of built-in (notched) or main screen.
        barRectAppKit = nil
        let screen = NSScreen.screens.first(where: {
            if #available(macOS 12.0, *) { return $0.safeAreaInsets.top > 0 }
            return false
        }) ?? NSScreen.main ?? NSScreen.screens.first
        let sf = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let x = round(sf.maxX - size.width - 16)
        let y = round(sf.maxY - 45 - size.height)
        return NSRect(x: x, y: max(sf.minY + 8, y), width: size.width, height: size.height)
    }

    func reloadPayload() {
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: dataPath)),
              let payload = try? JSONDecoder().decode(PanelPayload.self, from: data) else {
            if currentPayload == nil { shutdown() }
            return
        }
        currentPayload = payload

        let size = computePanelSize(rows: payload.rows, fonts: fonts)
        let frame = computeFrame(size: size, anchor: payload.anchor)

        for sub in rowsHost.subviews { sub.removeFromSuperview() }

        let bounds = NSRect(origin: .zero, size: size)
        effectView.frame = bounds
        tintView.frame = bounds
        rowsHost.frame = bounds

        var y: CGFloat = 0
        for row in payload.rows {
            let h = CGFloat(row.height)
            let rFrame = NSRect(x: 0, y: y, width: size.width, height: h)
            let rv = RowView(frame: rFrame, row: row, style: fonts.style(for: row.kind)) { [weak self] clicked in
                self?.handleRowClick(clicked)
            }
            rowsHost.addSubview(rv)
            y += h
        }

        panel.setFrame(frame, display: true)
    }

    func handleRowClick(_ row: PanelRow) {
        guard let action = row.action, !action.isEmpty else { return }
        let bin = currentPayload?.click_bin ?? (NSHomeDirectory() + "/bin/ai_usage")
        let shouldClose = row.closes ?? false

        if shouldClose {
            panel.orderOut(nil)
            removePidFile()
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: bin)
        proc.arguments = ["click", action]
        proc.standardInput = FileHandle.nullDevice
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        try? proc.run()

        if shouldClose {
            shutdown()
        }
    }

    func writePidFile() {
        let dir = (pidPath as NSString).deletingLastPathComponent
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let tmp = pidPath + ".tmp.\(getpid())"
        let text = "\(getpid())\n"
        if (try? text.write(toFile: tmp, atomically: false, encoding: .utf8)) != nil {
            rename(tmp, pidPath)
        }
    }

    func removePidFile() {
        guard let raw = try? String(contentsOfFile: pidPath, encoding: .utf8) else { return }
        if raw.trimmingCharacters(in: .whitespacesAndNewlines) == "\(getpid())" {
            try? FileManager.default.removeItem(atPath: pidPath)
        }
    }

    func shutdown() {
        if isClosing { return }
        isClosing = true
        if let mon = globalMouseMonitor {
            NSEvent.removeMonitor(mon)
            globalMouseMonitor = nil
        }
        panel?.orderOut(nil)
        removePidFile()
        NSApp.terminate(nil)
    }
}

// ── Entry point ─────────────────────────────────────────────────────────────

let args = CommandLine.arguments
if args.count == 2 && (args[1] == "--help" || args[1] == "-h") {
    print("usage: ai_panel <panel.json> <panel.pid>")
    exit(0)
}
guard args.count >= 3 else {
    fputs("usage: ai_panel <panel.json> <panel.pid>\n", stderr)
    exit(2)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let controller = PanelController(dataPath: args[1], pidPath: args[2])
    app.delegate = controller
    app.run()
}

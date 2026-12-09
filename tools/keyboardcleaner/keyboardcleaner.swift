import Cocoa
import IOKit.hid

let spaceKeyCode: Int64 = 49
let capsLockKeyCode: Int64 = 57
var holdCount = 0
let threshold = 50
var exitPending = false

let karabiner = "/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"

func runProcess(_ path: String, _ args: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    try? p.run()
    p.waitUntilExit()
}

func setColor(_ color: String) {
    runProcess("/opt/homebrew/bin/sketchybar", ["--set", "kb", "icon.color=\(color)"])
}

func forceCapsLockOff() {
    for _ in 0..<3 {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let deviceMatch: CFDictionary = [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
                                          kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard] as CFDictionary
        IOHIDManagerSetDeviceMatching(manager, deviceMatch)
        IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard let cfDevices = IOHIDManagerCopyDevices(manager) else { continue }
        let devices = cfDevices as! Set<IOHIDDevice>
        for device in devices {
            let elemMatch: CFDictionary = [kIOHIDElementUsagePageKey: kHIDPage_LEDs,
                                            kIOHIDElementUsageKey: kHIDUsage_LED_CapsLock] as CFDictionary
            guard let cfElements = IOHIDDeviceCopyMatchingElements(device, elemMatch, IOOptionBits(kIOHIDOptionsTypeNone)) else { continue }
            let elements = cfElements as! [IOHIDElement]
            for element in elements {
                let value = IOHIDValueCreateWithIntegerValue(kCFAllocatorDefault, element, mach_absolute_time(), 0)
                IOHIDDeviceSetValue(device, element, value)
            }
        }
        Thread.sleep(forTimeInterval: 0.05)
    }
}

func cleanup() {
    try? FileManager.default.removeItem(atPath: "/tmp/keyboard_block.pid")
    setColor("0xFFFC5753")
    runProcess(karabiner, ["--select-profile", "q"])
    runProcess("/bin/launchctl", ["kickstart", "-k", "gui/\(getuid())/org.pqrs.service.agent.karabiner_console_user_server"])
    runProcess("/usr/bin/open", ["-a", "mouseless"])
    Thread.sleep(forTimeInterval: 4.9)
    setColor("0xff4e4e4e")
}

let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue) |
                        (1 << CGEventType.keyUp.rawValue) |
                        (1 << CGEventType.flagsChanged.rawValue)

let callback: CGEventTapCallBack = { _, type, event, _ in
    if exitPending {
        if type == .keyUp {
            let key = event.getIntegerValueField(.keyboardEventKeycode)
            if key == spaceKeyCode {
                cleanup()
                exit(0)
            }
        }
        return nil
    }

    if type == .flagsChanged {
        let key = event.getIntegerValueField(.keyboardEventKeycode)
        if key == capsLockKeyCode {
            forceCapsLockOff()
        }
        return nil
    }

    if type == .keyDown {
        let key = event.getIntegerValueField(.keyboardEventKeycode)
        if key == spaceKeyCode {
            holdCount += 1
            if holdCount >= threshold {
                exitPending = true
                setColor("0xFFFC5753")
            }
        } else {
            holdCount = 0
        }
    } else if type == .keyUp {
        holdCount = 0
    }
    return nil
}

guard let tap = CGEvent.tapCreate(
    tap: CGEventTapLocation(rawValue: 0)!,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: mask,
    callback: callback,
    userInfo: nil
) else { exit(1) }

let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
CFRunLoopRun()

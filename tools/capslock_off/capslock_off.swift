import Foundation
import IOKit.hid

let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
let deviceMatch: NSDictionary = [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop,
                                  kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard]
IOHIDManagerSetDeviceMatching(manager, deviceMatch)
IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))

guard let cfDevices = IOHIDManagerCopyDevices(manager) else { exit(0) }
let devices = cfDevices as NSSet

for case let device as IOHIDDevice in devices {
    let elemMatch: NSDictionary = [kIOHIDElementUsagePageKey: kHIDPage_LEDs,
                                    kIOHIDElementUsageKey: kHIDUsage_LED_CapsLock]
    guard let cfElements = IOHIDDeviceCopyMatchingElements(device, elemMatch, IOOptionBits(kIOHIDOptionsTypeNone)) else { continue }
    for element in (cfElements as NSArray) {
        let elem = element as! IOHIDElement
        let value = IOHIDValueCreateWithIntegerValue(kCFAllocatorDefault, elem, mach_absolute_time(), 0)
        IOHIDDeviceSetValue(device, elem, value)
    }
}
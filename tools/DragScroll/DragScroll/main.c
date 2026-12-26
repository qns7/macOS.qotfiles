#include <ApplicationServices/ApplicationServices.h>

#define BUNDLE_ID CFSTR("com.emreyolcu.DragScroll")

// Modifier Masks: Control + Command
#define BASE_KEYS (kCGEventFlagMaskControl | kCGEventFlagMaskCommand)
#define SHIFT_KEY (kCGEventFlagMaskShift)

static int SPEED = 3;
static bool VERT_HOLDING = false;
static bool HORIZ_HOLDING = false;
static CGPoint ANCHOR_POINT;
static CFMachPortRef EVENT_TAP = NULL;
static CGEventSourceRef SCROLL_SOURCE = NULL;

void loadPreferences() {
    CFNumberRef val = (CFNumberRef)CFPreferencesCopyAppValue(CFSTR("speed"), BUNDLE_ID);
    if (val) {
        if (CFGetTypeID(val) == CFNumberGetTypeID()) {
            CFNumberGetValue(val, kCFNumberIntType, &SPEED);
        }
        CFRelease(val);
    }
}

static CGEventRef tapCallback(CGEventTapProxy proxy, CGEventType type, CGEventRef event, void *userInfo) {
    // macOS switches the tap off when a callback was too slow (or after some
    // user input / wake); without this, scrolling silently stops until restart.
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        if (EVENT_TAP) CGEventTapEnable(EVENT_TAP, true);
        // ctrl / cmd may have been released while the tap was off
        VERT_HOLDING = false;
        HORIZ_HOLDING = false;
        return event;
    }

    if (type == kCGEventFlagsChanged) {
        CGEventFlags flags = CGEventGetFlags(event);
        
        // Detect if both Ctrl and Cmd are held
        bool base_active = (flags & BASE_KEYS) == BASE_KEYS;
        bool now_horiz = base_active && (flags & SHIFT_KEY);
        bool now_vert = base_active && !(flags & SHIFT_KEY);

        if ((now_horiz || now_vert) && (!HORIZ_HOLDING && !VERT_HOLDING)) {
            ANCHOR_POINT = CGEventGetLocation(event);
        }
        
        HORIZ_HOLDING = now_horiz;
        VERT_HOLDING = now_vert;
        return event;
    }

    if (type == kCGEventMouseMoved && (VERT_HOLDING || HORIZ_HOLDING)) {
        int deltaX = (int)CGEventGetIntegerValueField(event, kCGMouseEventDeltaX);
        int deltaY = (int)CGEventGetIntegerValueField(event, kCGMouseEventDeltaY);

        if (!SCROLL_SOURCE) {
            SCROLL_SOURCE = CGEventSourceCreate(kCGEventSourceStateHIDSystemState);
        }

        CGEventRef scroll;
        if (HORIZ_HOLDING) {
            scroll = CGEventCreateScrollWheelEvent(SCROLL_SOURCE, kCGScrollEventUnitPixel, 2, 0, -SPEED * deltaX);
        } else {
            scroll = CGEventCreateScrollWheelEvent(SCROLL_SOURCE, kCGScrollEventUnitPixel, 2, -SPEED * deltaY, 0);
        }

        if (scroll) {
            // Clear flags so the system doesn't think Ctrl/Cmd are part of the scroll itself
            CGEventSetFlags(scroll, 0);
            CGEventTapPostEvent(proxy, scroll);
            CFRelease(scroll);
        }

        CGWarpMouseCursorPosition(ANCHOR_POINT);
        return NULL;
    }

    return event;
}

int main(void) {
    loadPreferences();
    const void *keys[] = { kAXTrustedCheckOptionPrompt };
    const void *values[] = { kCFBooleanTrue };
    CFDictionaryRef options = CFDictionaryCreate(NULL, keys, values, 1, &kCFCopyStringDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    bool trusted = AXIsProcessTrustedWithOptions(options);
    if (options) CFRelease(options);
    if (!trusted) return 1;

    CGEventMask mask = CGEventMaskBit(kCGEventMouseMoved) | CGEventMaskBit(kCGEventFlagsChanged);
    CFMachPortRef tap = CGEventTapCreate(kCGSessionEventTap, kCGTailAppendEventTap, kCGEventTapOptionDefault, mask, tapCallback, NULL);

    if (!tap) return 1;
    EVENT_TAP = tap;

    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0);
    CFRunLoopAddSource(CFRunLoopGetCurrent(), source, kCFRunLoopDefaultMode);
    CFRunLoopRun();

    return 0;
}
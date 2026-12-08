#if os(macOS)
import AppKit
#endif

/// 지금 눌려 있는 보조 키. (iOS/iPadOS 터치에서는 항상 false)
@MainActor
enum Modifiers {
    static var shift: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.shift)
        #else
        false
        #endif
    }

    static var command: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.command)
        #else
        false
        #endif
    }

    static var option: Bool {
        #if os(macOS)
        NSEvent.modifierFlags.contains(.option)
        #else
        false
        #endif
    }
}

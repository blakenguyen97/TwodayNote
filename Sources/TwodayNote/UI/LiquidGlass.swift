import AppKit
import SwiftUI

/// Settings > Giao diện > Liquid Glass. Off, the app uses the design from
/// before macOS 26: the popover, tabs, buttons, and menus are drawn the
/// classic way, and the Undo bar is a plain bar instead of glass.
///
/// macOS picks the design once, when the app starts, from the
/// UIDesignRequiresCompatibility key in Info.plist. Writing the file would
/// break the app's signature, so `applyAtLaunch` sets the key in the copy
/// already in memory, before AppKit reads it. A change needs a relaunch.
enum LiquidGlass {
    static let key = "appearance.liquidGlass"
    static let compatibilityKey = "UIDesignRequiresCompatibility"

    /// True on macOS 26 and later, the first with Liquid Glass. Before that the
    /// app always has the classic design and Settings hides the switch.
    static var isAvailable: Bool {
        if #available(macOS 26, *) { true } else { false }
    }

    /// The setting as it was at launch: what is on screen now.
    static let isOn = isAvailable && wanted

    /// The setting now, which may wait for a relaunch. On unless turned off.
    /// bool(forKey:) also reads "NO" from a launch argument.
    static var wanted: Bool {
        UserDefaults.standard.object(forKey: key) == nil || UserDefaults.standard.bool(forKey: key)
    }

    /// Call first thing in main, before NSApplication exists.
    static func applyAtLaunch() {
        guard !isOn, let info = CFBundleGetInfoDictionary(CFBundleGetMainBundle()) else { return }
        // The bundle's info dictionary is mutable in memory.
        let dictionary = unsafeBitCast(info, to: NSMutableDictionary.self)
        dictionary[compatibilityKey] = true
    }

    /// True when macOS is drawing the classic design.
    static var isClassic: Bool {
        Bundle.main.object(forInfoDictionaryKey: compatibilityKey) as? Bool ?? false
    }

    /// Quits and opens the app again, so the new setting takes effect.
    static func relaunch() {
        Relaunch.now()
    }
}

extension View {
    /// A floating control's background: Liquid Glass, or a plain bar when
    /// Liquid Glass is off.
    @ViewBuilder
    func floatingBackground<S: Shape>(in shape: S) -> some View {
        if #available(macOS 26, *), LiquidGlass.isOn {
            glassEffect(.regular, in: shape)
        } else {
            background(.bar, in: shape)
                .overlay { shape.stroke(.separator, lineWidth: 1) }
        }
    }
}

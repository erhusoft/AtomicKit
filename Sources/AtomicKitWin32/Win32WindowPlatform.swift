// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import Foundation
import AtomicGraphics

/// The platform of the windows on Windows: it answers with what NSWindow+Win32 and the toolbar, sheet and popover code
/// of this module do.
@MainActor
package final class Win32WindowPlatform: NSWindowPlatform {
    package init() {}

    package func makeNativeWindow(for window: NSWindow) { window.createNativeWindow() }
    package func ensureNativeWindow(for window: NSWindow) { window.ensureNativeWindow() }
    package func placeContent(of window: NSWindow) { window.placeContent() }
    package func toolbarItemsDidChange(in window: NSWindow) { window.toolbarItemsDidChange() }
    package func titlebarAccessoriesDidChange(in window: NSWindow) { window.toolbarAccessoryViews = window.bottomTitlebarAccessoryViews }
    package func toolbarAppearanceDidChange(in window: NSWindow) { window.toolbarAppearanceDidChange() }

    package func windowWillClose(_ window: NSWindow) {
        window.detachSheetsOnClose()
        window.closeAttachedPopoversOnClose()
    }

    package func hasOwnTitlebar(_ window: NSWindow) -> Bool { window.hasOwnTitlebar }
    package func reservedTopHeight(of window: NSWindow) -> Double { window.reservedTopHeight }

    package func titlebarHitMetrics(of window: NSWindow) -> (height: Double, buttonLeft: Double, buttonTop: Double)? {
        guard window.hasOwnTitlebar else { return nil }
        return (window.effectiveToolbarHeight, window.trafficLightX, window.trafficLightY - 0.5)
    }

    package func popoverContentFrame(of window: NSWindow) -> AtomicKitPortable.NSRect? { window.popoverContentFrame }
    package func toolbarTarget(of window: NSWindow, for event: NSEvent) -> NSView? { window.toolbarTarget(for: event) }
}
#endif

// SPDX-License-Identifier: Apache-2.0
#if os(Windows)
import AtomicKitPortable
import Foundation
import AtomicGraphics
import WinSDK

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
    package func styleDidChange(in window: NSWindow, from old: NSWindowStyleMask) { window.applyStyle(from: old) }
    package func collectionBehaviorDidChange(in window: NSWindow) { window.applyStyle(from: window.styleMask) }
    package func addChildWindow(_ child: NSWindow, to parent: NSWindow) { child.orderFront(ownedBy: parent) }
    package func removeChildWindow(_ child: NSWindow, from parent: NSWindow) {
        if let hwnd = child.hwnd { SetWindowLongPtrW(hwnd, GWLP_HWNDPARENT, 0) }
    }
    package func screen(of window: NSWindow) -> NSScreen? {
        let metrics = window.screenMetrics
        let dpi = window.hwnd.map { GetDpiForWindow($0) } ?? 96
        return NSScreen(frame: metrics.bounds, visibleFrame: metrics.visible, scaleFactor: Double(max(dpi, 96)) / 96)
    }
    package func draggedTypesDidChange(in window: NSWindow) { window.updateDropTarget() }
    package func accessibilityDidChange(in window: NSWindow) { Win32Accessibility.serve(window) }
    package func beginDraggingSession(_ session: NSDraggingSession, in window: NSWindow) { window.runDrag(session) }
    package func titlebarHeight(of window: NSWindow) -> Double {
        window.hasOwnTitlebar ? window.effectiveToolbarHeight + window.accessoriesHeight : 0
    }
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
    package func mouseLocation(in window: NSWindow) -> AtomicKitPortable.NSPoint { window.pointerLocation }
    package func behindWindowMaterialsDidChange(in window: NSWindow) {
        window.setSidebarBackdropWidth(window.behindWindowStripWidth)
    }
}
#endif
